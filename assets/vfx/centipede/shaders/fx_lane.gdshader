shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "fx_common.gdshaderinc"
// Danger lane: UV.x runs along the path, UV.y across it. `progress` fills towards the far end.
uniform vec4 color : source_color = vec4(1.0, 0.62, 0.17, 1.0);
uniform float progress = 0.0;
uniform float alpha = 1.0;
uniform float path_length = 8.0;
void fragment() {
	float x = UV.x * path_length; float side = abs(UV.y * 2.0 - 1.0); float aa = fwidth(side) * 1.2;
	float rim = smoothstep(0.86 - aa, 0.86, side) * (1.0 - smoothstep(0.95, 0.95 + aa, side));
	float ink = smoothstep(0.80 - aa, 0.80, side);
	float fill = step(UV.x, progress);
	float edge = exp(-pow((UV.x - progress) * path_length / 0.16, 2.0));
	// Arrowheads pointing along the path.
	float chev = step(0.62, fract(x * 0.55 + side * 0.55 - TIME * 1.6)) * step(side, 0.72);
	float body = step(side, 0.9) * (0.12 + fill * 0.26 + chev * 0.30);
	float vis = max(max(body, rim), edge * 0.9);
	float ends = smoothstep(0.0, 0.5, x) * smoothstep(0.0, 0.7, path_length - x);
	vec3 col = mix(color.rgb, vec3(1.0, 0.95, 0.85), clamp(edge, 0.0, 1.0));
	ALBEDO = mix(INK, col, clamp(vis / max(max(vis, ink * 0.7), 0.001), 0.0, 1.0));
	ALPHA = clamp(max(vis, ink * 0.7), 0.0, 1.0) * alpha * ends;
}
