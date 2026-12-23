shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "fx_common.gdshaderinc"
// Ground danger disc on a unit quad. `progress` is the radial timer: full = the hit lands.
uniform vec4 color : source_color = vec4(1.0, 0.165, 0.373, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.82, 0.86, 1.0);
uniform float progress = 0.0;
uniform float alpha = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x);
	float aa = fwidth(r) * 1.2;
	float rim = smoothstep(0.90 - aa, 0.90, r) * (1.0 - smoothstep(0.965, 0.965 + aa, r));
	float ink = smoothstep(0.865 - aa, 0.865, r) * (1.0 - smoothstep(1.0 - aa, 1.0, r));
	float fill = 1.0 - smoothstep(progress * 0.90 - aa, progress * 0.90 + aa, r);
	float edge = exp(-pow((r - progress * 0.90) / 0.022, 2.0)) * step(r, 0.9);
	float chev = step(0.5, fract(a / TAU * 24.0 + TIME * 0.35)) * step(0.70, r) * step(r, 0.82);
	float body = step(r, 0.9) * (0.13 + fill * 0.30 + chev * 0.28);
	vec3 col = mix(color.rgb, core.rgb, clamp(edge + rim * 0.25, 0.0, 1.0));
	float vis = max(max(body, rim), edge);
	ALBEDO = mix(INK, col, clamp(vis / max(max(vis, ink * 0.8), 0.001), 0.0, 1.0));
	ALPHA = clamp(max(vis, ink * 0.8), 0.0, 1.0) * alpha;
}
