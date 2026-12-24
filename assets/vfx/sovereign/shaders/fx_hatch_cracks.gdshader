shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Crimson-magenta fractures spreading over a hatch; full at the moment the tendril breaks through.
uniform float progress = 0.0;
uniform float alpha = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float bend = 0.30 * sin(r * 11.0) + 0.16 * sin(r * 23.0 + 1.0);
	float spoke = abs(fract((a + bend) / TAU * 9.0) - 0.5) * TAU / 9.0 * r;
	float reach = progress * 0.90;
	float crack = (1.0 - smoothstep(0.012, 0.035 + 0.03 * (1.0 - r), abs(spoke - 0.0))) * step(r, reach);
	float halo = exp(-spoke * 14.0) * step(r, reach) * 0.55;
	float aa = fwidth(r);
	float rim = smoothstep(0.90 - aa, 0.90, r) * (1.0 - smoothstep(0.96, 0.96 + aa, r));
	float fill = step(r, 0.9) * (0.12 + 0.22 * progress);
	float beat = 0.8 + 0.2 * sin(TIME * (10.0 + progress * 22.0));
	ALBEDO = mix(vec3(0.90, 0.11, 0.39), vec3(1.0, 0.82, 0.90), crack * 0.8);
	ALPHA = clamp(max(max(crack, halo), max(rim, fill)) * beat, 0.0, 1.0) * alpha;
}
