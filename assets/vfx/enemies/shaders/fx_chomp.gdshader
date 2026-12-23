shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Cartoon jaws snapping shut on a camera-facing quad. `t` runs 0..1.
uniform vec4 color : source_color = vec4(1.0, 0.42, 0.17, 1.0);
uniform float t = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
float jaw(vec2 p, float gap, float grow) {
	// Teeth pointing at the bite line; `gap` is the distance still open.
	float teeth = abs(fract(p.x * 3.0) - 0.5) * 2.0;
	float edge = gap + (1.0 - teeth) * 0.26 - grow;
	float arch = 0.78 - p.x * p.x * 0.55 + grow;
	return step(edge, p.y) * step(p.y, arch) * step(abs(p.x), 0.86 + grow);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float gap = 0.42 * (1.0 - smoothstep(0.0, 0.32, t)) - 0.02;
	vec2 up = vec2(p.x, -p.y); vec2 low = vec2(p.x + 0.166, p.y);
	float fill = max(jaw(up, gap, 0.0), jaw(low, gap, 0.0));
	float ink = max(jaw(up, gap, 0.07), jaw(low, gap, 0.07));
	float tip = smoothstep(0.55, 0.10, abs(p.y));
	ALBEDO = mix(INK, mix(color.rgb, vec3(1.0, 0.97, 0.90), tip), fill);
	ALPHA = max(fill, ink) * (1.0 - smoothstep(0.55, 1.0, t));
}
