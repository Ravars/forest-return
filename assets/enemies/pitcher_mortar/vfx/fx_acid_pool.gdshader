shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Digestive acid: churning liquid, popping bubbles and a crimson rim whose outer edge is the real hit radius.
uniform vec4 acid : source_color = vec4(0.831, 1.0, 0.2, 1.0);
uniform vec4 murk : source_color = vec4(0.310, 0.440, 0.050, 1.0);
uniform vec4 rim_color : source_color = vec4(0.850, 0.120, 0.215, 1.0);
uniform float grow = 1.0;
uniform float alpha = 1.0;
uniform float heat = 0.0; // Flashes on every damage tick.
uniform float seed = 0.0;
vec2 bubble(vec2 p, float scale, float speed) {
	vec2 q = p * scale + vec2(seed * 3.1, seed); vec2 id = floor(q); vec2 f = fract(q) - 0.5;
	float h = hash21(id); float ph = fract(TIME * speed * (0.6 + h) + h * 9.0);
	float dist = length(f - (vec2(hash21(id + 3.1), hash21(id + 7.7)) - 0.5) * 0.4);
	float rad = 0.30 * ph; float live = step(ph, 0.86) * step(0.45, h);
	return vec2((1.0 - smoothstep(0.03, 0.07, abs(dist - rad))) * live, step(dist, rad) * live);
}
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) / max(grow, 0.01); float r = length(p); float a = atan(p.y, p.x);
	float aa = fwidth(r) * 1.3;
	float inside = 1.0 - smoothstep(1.0 - aa, 1.0, r);
	float bite = 0.022 * sin(a * 9.0 + TIME * 1.6 + seed) + 0.016 * sin(a * 17.0 - TIME * 2.3);
	float rim = smoothstep(0.915 + bite - aa, 0.915 + bite, r) * inside;
	float ink = smoothstep(0.875 + bite - aa, 0.875 + bite, r) * (1.0 - rim) + smoothstep(0.978 - aa, 0.978, r);
	float foam = smoothstep(0.74, 0.86, r + (vnoise(p * 9.0 + vec2(TIME * 0.5, seed)) - 0.5) * 0.22) * (1.0 - rim);
	float churn = vnoise(p * 2.4 + vec2(TIME * 0.35, -TIME * 0.22) + seed) * 0.65 + vnoise(p * 5.5 - vec2(TIME * 0.4, TIME * 0.3)) * 0.35;
	vec2 big = bubble(p, 3.4, 0.8); vec2 small = bubble(p + 4.7, 7.5, 1.3);
	vec3 c = mix(murk.rgb, acid.rgb, 0.25 + 0.75 * smoothstep(0.42, 0.62, churn));
	c = mix(c, acid.rgb, max(foam, heat * 0.6));
	c = mix(c, acid.rgb * 0.8, max(big.y, small.y) * 0.5);
	c = mix(c, vec3(1.0, 1.0, 0.78), max(big.x, small.x * 0.55) * step(r, 0.88));
	c = mix(c, rim_color.rgb * (0.85 + 0.35 * sin(TIME * 7.0 + a * 3.0) * 0.5 + heat), rim);
	c = mix(c, INK, clamp(ink, 0.0, 1.0) * 0.85);
	ALBEDO = c;
	ALPHA = inside * alpha * mix(0.74, 0.96, clamp(rim + ink + foam * 0.5 + big.x + small.x, 0.0, 1.0));
}
