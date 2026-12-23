shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "fx_common.gdshaderinc"
// Crescent ribbon. UV.x = along the sweep, UV.y = 0 inner .. 1 outer edge. `head` leads, `tail` erases.
uniform vec4 color : source_color = vec4(1.0, 0.62, 0.17, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.97, 0.85, 1.0);
uniform float head = 0.0;
uniform float tail = 0.0;
void fragment() {
	float x = UV.x; float span = max(head - tail, 0.001); float k = clamp((x - tail) / span, 0.0, 1.0);
	float on = step(tail, x) * step(x, head);
	float n = vnoise(vec2(UV.y * 9.0, x * 5.0 - head * 3.0));
	float inner = 1.0 - k * (0.55 + 0.45 * n);
	float body = step(inner, UV.y);
	float ink = step(inner - 0.09, UV.y);
	float hot = smoothstep(0.72, 0.86, UV.y) * k;
	ALBEDO = mix(INK, mix(color.rgb, core.rgb, hot), body);
	ALPHA = on * max(body * (0.35 + 0.65 * k), ink * 0.7 * k);
}
