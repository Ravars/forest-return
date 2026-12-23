shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Motion-blur shell around the rolling Isopod: torn streaks racing forward around the X axis.
uniform vec4 streak : source_color = vec4(0.85, 0.80, 0.95, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.42, 0.17, 1.0);
uniform float strength = 1.0;
varying vec3 local;
void vertex() { local = normalize(VERTEX); }
void fragment() {
	float a = atan(local.y, local.z) / TAU;
	float band = floor(local.x * 9.0);
	float run = fract(a * 2.0 + TIME * 3.2 + hash21(vec2(band, 3.1)));
	float torn = step(0.42, vnoise(vec2(a * 9.0 + TIME * 14.0, local.x * 13.0)));
	float s = step(0.50, run) * run * torn * step(abs(local.x), 0.86);
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = smoothstep(0.62, 0.80, f);
	ALBEDO = mix(streak.rgb, rim.rgb, max(edge, step(run, 0.62)));
	ALPHA = clamp(s * 0.80 + edge * 0.60, 0.0, 0.9) * strength;
}
