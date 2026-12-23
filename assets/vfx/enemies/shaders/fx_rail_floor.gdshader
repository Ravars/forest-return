shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Floor strip showing the exact width of the railshot. Fills from the sides in as `progress` rises.
uniform vec4 color : source_color = vec4(1.0, 0.141, 0.259, 1.0);
uniform float progress = 0.0;
uniform float lock_amount = 0.0;
uniform float alpha = 1.0;
uniform float path_length = 10.0;
void fragment() {
	float x = UV.x * path_length;
	float side = abs(UV.y * 2.0 - 1.0);
	float aa = fwidth(side) * 1.3;
	float rim = smoothstep(0.80 - aa, 0.80, side) * (1.0 - smoothstep(0.94, 0.94 + aa, side));
	float ink = smoothstep(0.70 - aa, 0.70, side) * (1.0 - rim);
	float fill = step(1.0 - progress, side) * step(side, 0.80);
	float tick = step(0.86, fract(x * 1.0)) * step(side, 0.80);
	float vis = rim * 0.95 + fill * mix(0.22, 0.55, lock_amount) + tick * 0.22 + 0.05;
	float ends = smoothstep(0.0, 0.8, x) * smoothstep(0.0, 0.5, path_length - x);
	vec3 col = mix(color.rgb, vec3(1.0, 0.90, 0.88), lock_amount * (0.45 + 0.35 * sin(TIME * 60.0)));
	ALBEDO = mix(col, INK, ink * 0.8);
	ALPHA = clamp(max(vis, ink * 0.45), 0.0, 1.0) * alpha * ends * step(side, 0.96);
}
