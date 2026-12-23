shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Briar circle on the floor: thorny vines spiral outwards and carry leaves and blossoms.
uniform vec4 vine : source_color = vec4(0.36, 0.78, 0.30, 1.0);
uniform vec4 blossom : source_color = vec4(1.0, 0.66, 0.79, 1.0);
uniform vec4 pollen : source_color = vec4(1.0, 0.83, 0.42, 1.0);
uniform float reach = 0.0;
uniform float fade = 0.0;
uniform float arms = 6.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x);
	float grow = step(r, reach * 0.94) * step(0.10, r);
	float s = a * arms / TAU + r * 1.5; float d = abs(fract(s) - 0.5) * TAU * r / arms;         // distance to the closest arm
	float side = sign(fract(s) - 0.5);
	float wob = 0.018 * sin(r * 42.0); float v = step(abs(d + wob * side), 0.022 * (1.2 - r));
	float ink = step(abs(d + wob * side), 0.022 * (1.2 - r) + 0.014);
	float cell = fract(r * 7.0 + 0.5 * step(0.0, side)); float leaf = step(d, 0.085 * sin(3.1416 * clamp((cell - 0.15) / 0.55, 0.0, 1.0)) * step(0.15, cell) * step(cell, 0.70));
	float ring = r / 0.94; float pet = 0.90 + 0.07 * abs(cos(a * arms));
	float rim = step(abs(ring - pet), 0.028) * step(0.92, reach); float rimink = step(abs(ring - pet), 0.044) * step(0.92, reach);
	vec3 c = mix(vine.rgb * 0.75, vine.rgb, leaf); c = mix(c, pollen.rgb, v * step(reach - r, 0.14));
	float body = max(v, leaf) * grow; float o = max(body, rim);
	ALBEDO = mix(INK, mix(c, blossom.rgb, rim), o);
	ALPHA = max(o, max(ink * grow, rimink) * 0.6) * (1.0 - fade) * step(vnoise(p * 9.0) * 0.999, 1.15 - fade * 1.2) * step(r, 1.0);
}
