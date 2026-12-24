shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Floor fan for a swinging attack. UV.x runs the way it swings, UV.y outwards.
// `progress` fills it, `head` eats away the part already swept.
uniform vec4 color : source_color = vec4(1.0, 0.141, 0.259, 1.0);
uniform float progress = 0.0;
uniform float lock_amount = 0.0;
uniform float head = 0.0;
void fragment() {
	float ax = fwidth(UV.x) * 1.3;
	float ay = fwidth(UV.y) * 1.3;
	float edge = max(1.0 - smoothstep(0.012, 0.012 + ax, UV.x), max(smoothstep(0.988 - ax, 0.988, UV.x), smoothstep(0.965 - ay, 0.965, UV.y)));
	float fill = 1.0 - smoothstep(progress - ay, progress, UV.y);
	// Chevrons run the way the light will go.
	float chevron = step(0.80, fract(UV.x * 7.0 - abs(UV.y - 0.62) * 1.6 - TIME * 1.3)) * step(0.36, UV.y) * step(UV.y, 0.88);
	float vis = max(edge * 0.95, 0.10 + fill * mix(0.16, 0.34, lock_amount) + chevron * 0.45);
	vec3 col = mix(color.rgb, vec3(1.0, 0.90, 0.88), lock_amount * (0.35 + 0.35 * sin(TIME * 60.0)));
	ALBEDO = col;
	ALPHA = clamp(vis, 0.0, 1.0) * smoothstep(0.02, 0.16, UV.y) * step(head, UV.x);
}
