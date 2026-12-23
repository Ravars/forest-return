shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "hv_common.gdshaderinc"
// Heated floor vent on a unit quad: `warn` is the countdown, `erupt` the live fire.
uniform float warn = 0.0;
uniform float erupt = 0.0;
uniform float active = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = max(abs(p.x), abs(p.y)); float aa = fwidth(d) * 1.2;
	float rim = smoothstep(0.90 - aa, 0.90, d) * (1.0 - smoothstep(0.965, 0.965 + aa, d));
	float ink = smoothstep(0.86 - aa, 0.86, d);
	float fill = 1.0 - smoothstep(warn * 0.9 - aa, warn * 0.9 + aa, d);
	float stripes = step(0.5, fract((p.x + p.y) * 3.0 - TIME * 0.7)) * smoothstep(0.68, 0.70, d) * step(d, 0.86);
	float body = step(d, 0.9) * (0.12 + fill * 0.34 + stripes * 0.34);
	float vis = max(body, rim);
	vec3 col = mix(vec3(1.0, 0.10, 0.02), vec3(1.0, 0.55, 0.12), max(fill * 0.4, stripes));
	float n = hv_noise(p * 4.0 + vec2(TIME * 0.6, -TIME * 1.7)) * 0.6 + hv_noise(p * 9.0 - vec2(0.0, TIME * 2.6)) * 0.4;
	float slots = 0.72 + 0.28 * step(0.3, fract(p.x * 5.0));
	vec3 fire = fire_ramp(clamp(n * 0.7 + erupt * 0.45, 0.0, 1.0)) * slots;
	ALBEDO = mix(mix(INK, col, clamp(vis / max(max(vis, ink * 0.8), 0.001), 0.0, 1.0)), fire, erupt * step(d, 0.93));
	ALPHA = clamp(max(max(vis, ink * 0.8), erupt * 0.94), 0.0, 1.0) * active * step(d, 0.99);
}
