shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Sniper sight-line and rail beam. UV.x runs along the shot, UV.y across it.
// `lock` 0 = thin crimson tracking laser, 1 = blinding locked beam. `t` 0..1 burns a fired beam out.
uniform vec4 color : source_color = vec4(1.0, 0.141, 0.259, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.92, 0.90, 1.0);
uniform float lock_amount = 0.0;
uniform float t = 0.0;
uniform float alpha = 1.0;
uniform float path_length = 10.0;
void fragment() {
	float x = UV.x * path_length;
	float side = abs(UV.y * 2.0 - 1.0);
	float wobble = (vnoise(vec2(x * 2.2 - TIME * 14.0, t * 9.0)) - 0.5) * 0.7 * t;
	float width = mix(0.16, 0.62, lock_amount) * (1.0 - t * 0.85);
	float body = 1.0 - smoothstep(width * 0.55, width, abs(side + wobble));
	float hot = 1.0 - smoothstep(width * 0.18, width * 0.42, abs(side + wobble));
	float halo = exp(-side * mix(7.0, 3.2, lock_amount)) * mix(0.35, 0.65, lock_amount) * (1.0 - side);
	float dash = mix(0.55 + 0.45 * step(0.35, fract(x * 1.1 - TIME * 3.0)), 1.0, lock_amount);
	float ends = smoothstep(0.0, 0.35, x);
	ALBEDO = mix(color.rgb, core.rgb, clamp(hot * mix(0.35, 1.0, lock_amount), 0.0, 1.0));
	ALPHA = clamp(body * dash + halo, 0.0, 1.0) * ends * alpha * (1.0 - t * t);
}
