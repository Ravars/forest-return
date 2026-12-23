shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Petal-edged crescent, tapered at both ends. UV.x = along the sweep, UV.y = 0 inner .. 1 outer edge.
uniform vec4 color : source_color = vec4(1.0, 0.62, 0.76, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.97, 0.90, 1.0);
uniform float head = 0.0;
uniform float tail = 0.0;
uniform float lobes = 5.0;
void fragment() {
	float x = UV.x; float k = clamp((x - tail) / max(head - tail, 0.001), 0.0, 1.0);
	float on = step(tail, x) * step(x, head);
	float env = pow(k, 0.7) * pow(1.0 - k, 0.45) * 1.55;
	float edge = 0.93 - 0.09 * (1.0 - pow(abs(sin(x * lobes * 3.1416)), 0.5)) - 0.10 * (1.0 - min(env, 1.0));
	float inner = edge - env * (0.50 + 0.12 * vnoise(vec2(x * 7.0, 2.0)));
	float body = step(inner, UV.y) * step(UV.y, edge); float ink = step(inner - 0.05, UV.y) * step(UV.y, edge + 0.045) * step(0.12, env);
	float hot = smoothstep(edge - env * 0.26, edge - env * 0.12, UV.y);
	ALBEDO = mix(INK, mix(color.rgb, core.rgb, hot), body);
	ALPHA = on * max(body * (0.55 + 0.45 * k), ink * 0.75);
}
