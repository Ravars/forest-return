shader_type spatial;
render_mode unshaded;
varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float a = sin(spot.x * 9.0 + TIME * 1.1 + sin(spot.y * 7.0 - TIME * 0.7) * 1.6);
	float b = sin(spot.y * 11.0 - TIME * 0.9 + sin(spot.x * 6.0 + TIME * 0.8) * 1.4);
	float line = smoothstep(0.75, 1.0, 1.0 - abs(a + b) * 0.5);
	ALBEDO = mix(vec3(0.05, 0.34, 0.34), vec3(0.55, 1.0, 0.92), line * 0.7 + 0.12);
}
