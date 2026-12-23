shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Thorn-shaped thrust. UV.y = 1 at the hand, 0 at the point. `t` shoots it out, then the tail catches up.
uniform vec4 color : source_color = vec4(1.0, 0.62, 0.76, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.97, 0.90, 1.0);
uniform float t = 0.0;
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0); float y = 1.0 - UV.y;
	float head = min(t * 2.6, 1.0); float tail = smoothstep(0.30, 1.0, t);
	float k = clamp((y - tail) / max(head - tail, 0.001), 0.0, 1.0);
	float thorn = abs(fract(y * 5.0) - 0.15) * 0.10 * (1.0 - k);
	float env = pow(k, 0.45) * pow(1.0 - k, 0.85) * 1.75;
	float w = env * (0.66 + thorn * 2.0 + 0.14 * vnoise(vec2(y * 14.0, 3.0)));
	float on = step(tail, y) * step(y, head);
	float body = step(x, w) * on; float ink = step(x, w + 0.10 * sqrt(env)) * on; float hot = step(x, w * 0.42) * on;
	ALBEDO = mix(INK, mix(color.rgb, core.rgb, hot), body); ALPHA = max(body, ink * 0.75) * (1.0 - tail * 0.4);
}
