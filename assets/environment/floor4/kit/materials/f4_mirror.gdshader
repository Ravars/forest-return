shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// The mirage: old mirror glass. A warm sky slides over it as the camera moves, and cracks give it away.
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - wp);
	vec2 r = wp.xz * 0.35 - to_eye.xz * 1.6;
	float cloud = n(r * 1.3 + vec2(TIME * 0.05, 0.0)) * 0.65 + n(r * 3.4) * 0.35;
	vec3 c = mix(vec3(0.40, 0.33, 0.29), vec3(0.72, 0.58, 0.46), smoothstep(0.30, 0.72, cloud));
	float a = abs(n(wp.xz * 1.15 + 7.0) - 0.5);
	float b = abs(n(wp.xz * 1.9 + 31.0) - 0.5);
	float crack = 1.0 - smoothstep(0.004, 0.014, min(a, b * 1.6));
	float spot = smoothstep(0.66, 0.78, n(wp.xz * 5.0));
	ALBEDO = mix(mix(c, vec3(0.22, 0.17, 0.15), spot * 0.35), vec3(0.16, 0.11, 0.10), crack * 0.8);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
}
