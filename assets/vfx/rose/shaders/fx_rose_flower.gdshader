shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// A drawn rose. `open` 0 = tight bud, 1 = full bloom; petals unfold layer by layer from the heart.
uniform vec4 deep : source_color = vec4(0.80, 0.22, 0.42, 1.0);
uniform vec4 petal : source_color = vec4(1.0, 0.56, 0.72, 1.0);
uniform vec4 tip : source_color = vec4(1.0, 0.93, 0.90, 1.0);
uniform vec4 heart : source_color = vec4(1.0, 0.80, 0.36, 1.0);
uniform float open = 1.0;
uniform float alpha = 1.0;
uniform float glow = 0.0;
uniform float turn = 0.0;
uniform float billboard = 0.0;
void vertex() {
	if (billboard > 0.5) {
		vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		mat4 m = mat4(INV_VIEW_MATRIX[0] * s.x, INV_VIEW_MATRIX[1] * s.y, INV_VIEW_MATRIX[2] * s.z, MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = VIEW_MATRIX * m;
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) + turn;
	vec3 c = vec3(0.0); float on = 0.0;
	for (int i = 0; i < 5; i++) {
		float f = float(i) / 4.0;                                  // 0 = outer ring, 1 = heart
		float o = clamp(open * 1.9 - (1.0 - f) * 0.9, 0.0, 1.0);      // the heart opens first
		float n = 6.0 - f * 3.0;
		float w = abs(cos(0.5 * n * (a + f * 2.3 + open * (1.0 - f) * 0.8)));
		float R = mix(0.95, 0.20, pow(f, 0.8)) * o * (0.74 + 0.26 * pow(w, 0.55)) - 0.05 * smoothstep(0.93, 1.0, w) * (1.0 - f);
		if (r < R) {
			float k = r / max(R, 0.001);
			vec3 pc = mix(deep.rgb, petal.rgb, smoothstep(0.35, 0.80, k)); pc = mix(pc, tip.rgb, smoothstep(0.80, 0.97, k));
			pc = mix(pc, deep.rgb * 0.55, smoothstep(0.30, 0.0, w) * 0.8);
			c = mix(pc, INK, step(R - 0.035 - 0.02 * (1.0 - f), r)); on = 1.0;
		}
	}
	c = mix(c, heart.rgb, step(r, 0.085 * smoothstep(0.35, 0.9, open)));
	c += (petal.rgb * 0.5 + heart.rgb * 0.3) * glow * (0.35 + 0.35 * sin(TIME * 9.0)) * on;
	ALBEDO = c; ALPHA = on * alpha;
}
