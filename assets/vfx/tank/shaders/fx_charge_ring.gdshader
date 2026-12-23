shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Rune circle under the Tank. `fill` winds the ring up while charging; `ready` flips it to the
// white release window, which closes as `ready` runs 1 -> 0.
uniform vec4 color : source_color = vec4(0.40, 1.0, 0.94, 1.0);
uniform vec4 sap : source_color = vec4(0.30, 1.0, 0.20, 1.0);
uniform float fill = 0.0;
uniform float ready = 0.0;
uniform float alpha = 1.0;
float band(float r, float c, float w) { return step(abs(r - c), w); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.x, -p.y) / TAU; float u = fract(a + 0.5);
	float on = step(abs(a) * 2.0, fill);
	float track = band(r, 0.80, 0.052);
	float ring = band(r, 0.80, 0.034) * on;
	float spin = fract(a * 8.0 + TIME * (0.15 + fill * 0.5));
	float glyph = band(r, 0.62 + 0.05 * abs(spin - 0.5), 0.018) * step(0.22, spin) * step(spin, 0.78) * on;
	float leaf = band(r, 0.93, 0.030 * (1.0 - abs(fract(u * 12.0) - 0.5) * 2.0)) * on;
	float window = band(r, mix(0.80, 1.0, ready) - 0.02, 0.05) * step(0.01, ready);
	float haze = smoothstep(0.80, 0.30, r) * 0.0 + smoothstep(0.35, 0.80, r) * step(r, 0.80) * 0.20 * fill;
	vec3 c = mix(color.rgb, sap.rgb, leaf); c = mix(c, vec3(1.0), max(window, step(0.99, fill) * ring));
	float body = max(max(ring, glyph), max(leaf, window));
	ALBEDO = mix(mix(color.rgb, INK, track), c, body);
	ALPHA = max(max(body, track * 0.45), haze) * alpha * step(r, 0.99);
}
