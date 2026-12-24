shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Floor of the rotunda during the sunburst: everything lit is dangerous, the wedges behind the shields are safe.
uniform vec2 shade0 = vec2(0.0); // zero length = that shield is gone
uniform vec2 shade1 = vec2(0.0);
uniform vec2 shade2 = vec2(0.0);
uniform float half_angle = 0.42;
uniform float progress = 0.0; // 1 = the flash goes off
uniform float flash = 0.0;
uniform float inner = 0.14;
uniform vec4 warn : source_color = vec4(1.0, 0.62, 0.17, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.14, 0.26, 1.0);
uniform vec4 safe : source_color = vec4(0.30, 1.0, 0.75, 1.0);
float off_axis(vec2 d, vec2 s) { return length(s) < 0.5 ? 9.0 : acos(clamp(dot(d, normalize(s)), -1.0, 1.0)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 d = p / max(r, 0.0001);
	float a = min(off_axis(d, shade0), min(off_axis(d, shade1), off_axis(d, shade2)));
	float aa = max(fwidth(a), 0.003);
	float shade = 1.0 - smoothstep(half_angle - aa, half_angle + aa, a);
	float edge = exp(-pow((a - half_angle) * r / 0.012, 2.0));
	vec3 col = mix(warn.rgb, hot.rgb, smoothstep(0.35, 0.95, progress));
	float rays = 0.5 + 0.5 * sin(atan(p.y, p.x) * 44.0 + TIME * 0.6);
	float front = exp(-pow((r - mix(inner, 1.0, progress)) / 0.035, 2.0));
	float lit = 0.16 + 0.36 * progress * progress + 0.10 * rays * progress + 0.45 * front + 0.75 * flash;
	float mask = smoothstep(inner - 0.01, inner + 0.01, r) * (1.0 - smoothstep(0.93, 1.0, r));
	vec3 lit_col = mix(col, vec3(1.0, 0.95, 0.80), clamp(flash + front * 0.4, 0.0, 1.0));
	ALBEDO = mix(lit_col, mix(vec3(0.02, 0.10, 0.12), safe.rgb, edge), max(shade, edge * 0.9));
	ALPHA = clamp(mix(lit, 0.34, shade) + edge * 0.6, 0.0, 0.95) * mask;
}
