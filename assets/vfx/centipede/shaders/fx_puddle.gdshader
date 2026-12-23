shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "fx_common.gdshaderinc"
// Toxic puddle: inked wobbling border, oily rim, rising bubbles and a glossy highlight.
uniform vec4 color : source_color = vec4(0.682, 0.910, 0.118, 1.0);
uniform vec4 oil : source_color = vec4(0.231, 0.302, 0.071, 1.0);
uniform float alpha = 1.0;
uniform float grow = 1.0;
uniform float seed = 0.0;
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) / max(grow, 0.01); float r = length(p); float a = atan(p.y, p.x);
	float wob = sin(a * 3.0 + TIME * 1.1 + seed) * 0.022 + sin(a * 7.0 - TIME * 1.7 + seed * 2.0) * 0.014;
	float d = r + wob; float aa = fwidth(r) * 1.3;
	float inside = 1.0 - smoothstep(0.955 - aa, 0.955, d);
	float fill = 1.0 - smoothstep(0.905 - aa, 0.905, d);
	float rim = smoothstep(0.76, 0.80, d) * fill;
	vec2 q = p * 3.1 + vec2(seed); vec2 id = floor(q); vec2 f = fract(q) - 0.5;
	float h = hash21(id); float ph = fract(TIME * (0.45 + h * 0.6) + h * 7.0); float br = 0.36 * ph;
	float dist = length(f - (vec2(hash21(id + 3.1), hash21(id + 7.7)) - 0.5) * 0.35);
	float bub = (1.0 - smoothstep(0.03, 0.06, abs(dist - br))) * step(ph, 0.88) * step(d, 0.76);
	float swirl = smoothstep(0.52, 0.58, vnoise(p * 2.6 + vec2(TIME * 0.25, -TIME * 0.18) + seed));
	vec3 c = mix(oil.rgb, color.rgb, 0.42 + 0.33 * swirl);
	c = mix(c, color.rgb, rim); c = mix(c, color.rgb * 1.15 + 0.12, bub);
	c = mix(c, vec3(1.0), (1.0 - smoothstep(0.02, 0.05, abs(length(p - vec2(-0.05, 0.05)) - 0.66))) * smoothstep(0.35, 0.7, -(p.x + p.y) * 0.7) * 0.55);
	ALBEDO = mix(INK, c, fill);
	ALPHA = inside * alpha * mix(0.62, 0.95, max(rim, max(bub, 1.0 - fill)));
}
