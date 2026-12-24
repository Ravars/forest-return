shader_type spatial;
render_mode cull_back;
// Jewel-beetle chrome: emerald face on, cyan then violet as it turns away, with a slow oil-slick sheen.
uniform vec4 turned_color : source_color = vec4(1.0, 0.66, 0.10, 1.0);
uniform float turned = 0.0;
uniform float dull = 0.0;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float slick = f + 0.10 * sin(local.z * 5.0 + local.y * 4.0 + TIME * 0.7);
	vec3 emerald = vec3(0.0, 0.42, 0.20);
	vec3 cyan = vec3(0.0, 0.42, 0.72);
	vec3 violet = vec3(0.20, 0.07, 0.72);
	vec3 c = mix(emerald, cyan, smoothstep(0.16, 0.48, slick));
	c = mix(c, violet, smoothstep(0.52, 0.85, slick));
	float band = exp(-pow((fract(local.z * 0.35 - TIME * 0.5) - 0.5) / 0.045, 2.0));
	c += vec3(0.25, 0.32, 0.30) * band * (1.0 - dull);
	c = mix(c, turned_color.rgb * (0.75 + 0.35 * f), turned * 0.9);
	c = mix(c, vec3(0.07, 0.08, 0.09), dull * 0.65);
	ALBEDO = c;
	METALLIC = 0.30;
	ROUGHNESS = mix(0.20, 0.7, dull);
	SPECULAR = 0.8;
	EMISSION = c * (0.12 + 0.30 * turned) * (1.0 - dull);
}
