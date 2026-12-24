shader_type spatial;
render_mode cull_back;
// Beetle-shell enamel: hue slides emerald, cyan, violet with the viewing angle.
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.3);
	vec3 a = COLOR.rgb;
	vec3 b = COLOR.gbr;
	vec3 c = mix(mix(a, b, smoothstep(0.10, 0.55, f)), vec3(0.75, 0.90, 1.0), smoothstep(0.70, 1.0, f) * 0.7);
	ALBEDO = c * 1.1;
	METALLIC = 0.35;
	ROUGHNESS = 0.16;
	SPECULAR = 0.8;
	EMISSION = c * 0.10;
}
