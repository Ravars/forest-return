shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "fx_common.gdshaderinc"
// Liquid sap running along UV.y (metres). Used by the floor channels and the boss's spine tubes.
uniform vec4 low : source_color = vec4(0.137, 0.353, 0.290, 1.0);
uniform vec4 high : source_color = vec4(0.302, 1.0, 0.745, 1.0);
uniform float speed = 1.4;
uniform float energy = 0.5;
uniform float spacing = 0.55;
uniform float edge_dark = 1.0;
void fragment() {
	float s = UV.y * spacing - TIME * speed * spacing;
	float n = vnoise(vec2(UV.x * 3.0, UV.y * 4.0 - TIME * speed * 3.0));
	float p = pow(0.5 + 0.5 * sin(s * TAU + n * 0.9), 4.0);
	float m = smoothstep(0.0, 0.16, UV.x) * (1.0 - smoothstep(0.84, 1.0, UV.x));
	vec3 c = mix(low.rgb * (0.55 + 0.5 * n), high.rgb, clamp(p * energy + energy * 0.16, 0.0, 1.0));
	ALBEDO = mix(c, c * mix(0.25, 1.0, m), edge_dark);
}
