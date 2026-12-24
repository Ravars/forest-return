shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// The Lotus-Tender's ring: a lotus drawn in light. `pulse` 0..1 sends one wave outwards.
uniform vec4 color : source_color = vec4(0.302, 1.0, 0.745, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.941, 0.541, 1.0);
uniform float grow = 1.0;
uniform float pulse = 1.0;
uniform float alpha = 1.0;
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) / max(grow, 0.01);
	float r = length(p);
	float a = atan(p.y, p.x) + TIME * 0.18;
	float aa = fwidth(r) * 1.4;
	float rim = smoothstep(0.925 - aa, 0.925, r) * (1.0 - smoothstep(0.972, 0.972 + aa, r));
	float ink = smoothstep(0.90 - aa, 0.90, r) * (1.0 - smoothstep(0.995, 0.995 + aa, r));
	float petal = abs(cos(a * 4.0));
	float outline = 1.0 - smoothstep(0.012, 0.012 + aa * 1.5, abs(r - 0.34 - 0.50 * pow(petal, 0.6)));
	float inner = 1.0 - smoothstep(0.010, 0.010 + aa * 1.5, abs(r - 0.20 - 0.26 * pow(abs(sin(a * 4.0)), 0.6)));
	float wave = exp(-pow((r - pulse * 0.95) / 0.075, 2.0)) * (1.0 - pulse) * 1.3;
	float body = 0.13 + 0.10 * (1.0 - smoothstep(0.0, 0.9, r));
	float vis = max(max(rim, max(outline, inner) * 0.60), max(wave, body)) * step(r, 0.995);
	ALBEDO = mix(mix(color.rgb, core.rgb, clamp(wave + inner * 0.6, 0.0, 1.0)), INK, ink * (1.0 - rim) * 0.7);
	ALPHA = clamp(vis, 0.0, 1.0) * alpha;
}
