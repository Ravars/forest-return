shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "hv_common.gdshaderinc"
// Danger wedge on a unit quad, opening towards -Z. The rim is the edge of the damaging zone.
// `progress` fills outwards, or across the wedge from `sweep_from` (-1 / 1) when that is set.
uniform vec4 color : source_color = vec4(1.0, 0.165, 0.373, 1.0);
uniform float half_angle = 1.3;
uniform float progress = 0.0;
uniform float sweep_from = 0.0;
uniform float alpha = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.x, -p.y);
	float aa = fwidth(r) * 1.2;
	float to_side = (half_angle - abs(a)) * r;
	float inside = step(0.0, to_side) * step(r, 1.0);
	float border = min(to_side, 1.0 - r);
	float rim = smoothstep(0.012, 0.012 + aa, border) * (1.0 - smoothstep(0.045, 0.045 + aa, border));
	float across = sweep_from < 0.0 ? (a + half_angle) : (half_angle - a);
	float k = abs(sweep_from) > 0.5 ? across / (2.0 * half_angle) : r;
	float fill = 1.0 - smoothstep(progress - aa, progress + aa, k);
	float edge = exp(-pow((k - progress) / 0.018, 2.0));
	float dirn = abs(sweep_from) > 0.5 ? -sweep_from * a * 5.0 + r * 1.2 : r * 5.0;
	float chev = step(0.62, fract(dirn - TIME * 1.1)) * smoothstep(0.35, 0.5, r);
	float body = 0.12 + fill * 0.28 + chev * 0.16;
	float vis = max(max(body, rim), edge * 0.85);
	float ink = 1.0 - smoothstep(0.055, 0.07, border);
	vec3 col = mix(color.rgb, vec3(1.0, 0.92, 0.82), clamp(edge + rim * 0.2, 0.0, 1.0));
	ALBEDO = mix(INK, col, clamp(vis / max(max(vis, ink * 0.75), 0.001), 0.0, 1.0));
	ALPHA = clamp(max(vis, ink * 0.75), 0.0, 1.0) * alpha * inside * smoothstep(0.10, 0.2, r);
}
