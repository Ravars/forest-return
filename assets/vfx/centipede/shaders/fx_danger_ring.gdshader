shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "fx_common.gdshaderinc"
// Travelling danger ring on a unit quad. The bright band is exactly the damaging zone.
uniform vec4 color : source_color = vec4(1.0, 0.165, 0.373, 1.0);
uniform float radius = 0.3;
uniform float half_width = 0.035;
uniform float alpha = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) / TAU;
	float aa = fwidth(r) * 1.2; float d = abs(r - radius);
	float band = 1.0 - smoothstep(half_width - aa, half_width + aa, d);
	float ink = 1.0 - smoothstep(half_width * 1.35 - aa, half_width * 1.35 + aa, d);
	float hot = smoothstep(0.0, half_width, r - radius);
	float n = vnoise(vec2(abs(a) * 60.0, r * 24.0 - TIME * 3.0));
	float wake = smoothstep(radius - half_width * 6.0, radius, r) * step(r, radius) * step(0.45, n) * 0.35;
	ALBEDO = mix(mix(INK, color.rgb, step(ink, 0.5)), mix(color.rgb, vec3(1.0, 0.88, 0.9), hot), band);
	ALPHA = max(max(band, ink * 0.8), wake) * alpha * step(r, 0.995);
}
