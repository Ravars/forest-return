shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Glowing skid left on the floor. UV.x 0 = tail, 1 = ball.
uniform vec4 color : source_color = vec4(1.0, 0.42, 0.17, 1.0);
void fragment() {
	float side = abs(UV.y * 2.0 - 1.0);
	float tear = vnoise(vec2(UV.x * 16.0 - TIME * 5.0, UV.y * 7.0)) * 0.7 + vnoise(vec2(UV.x * 40.0, UV.y * 15.0)) * 0.3;
	float body = step(side + (1.0 - UV.x) * 0.55, 0.45 + tear * 0.65);
	float core = step(side, 0.22 * UV.x + 0.05) * step(0.30, tear);
	float ink = step(side + (1.0 - UV.x) * 0.55, 0.60 + tear * 0.65);
	ALBEDO = mix(INK, mix(color.rgb, vec3(1.0, 0.90, 0.72), core), body);
	ALPHA = max(body * 0.85, ink * 0.5) * smoothstep(0.0, 0.45, UV.x);
}
