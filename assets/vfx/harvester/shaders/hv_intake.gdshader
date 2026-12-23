shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "hv_common.gdshaderinc"
// Wind spiralling into the furnace, on a unit quad.
uniform vec4 color : source_color = vec4(1.0, 0.62, 0.24, 1.0);
uniform float power = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) / TAU;
	float swirl = a + log(max(r, 0.02)) * 0.42;
	float arms = fract(swirl * 7.0 + TIME * 0.9);
	float gate = hv_noise(vec2(floor(swirl * 7.0 + TIME * 0.9) * 3.7, r * 5.0 + TIME * 5.0));
	float streak = smoothstep(0.74, 0.86, arms) * (1.0 - smoothstep(0.93, 1.0, arms)) * step(0.42, gate);
	float fade = smoothstep(0.12, 0.3, r) * (1.0 - smoothstep(0.7, 1.0, r));
	float pulse = exp(-pow((r - (1.0 - fract(TIME * 0.9))) / 0.035, 2.0)) * 0.6;
	ALBEDO = mix(color.rgb, vec3(1.0, 0.93, 0.8), streak * 0.5);
	ALPHA = clamp((streak * 0.75 + pulse + 0.07) * fade * power, 0.0, 1.0);
}
