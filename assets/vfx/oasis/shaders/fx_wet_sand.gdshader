shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// The arena's floor in the rain: mud and puddles spreading out from the pump, later grass growing the same way.
uniform float reach = 0.0;
uniform float grass = 0.0;
uniform vec3 centre = vec3(0.0);
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float a = n(p * 0.45 + 3.0) * 0.6 + n(p * 1.3) * 0.4;
	float fine = n(p * 5.0);
	float d = distance(p, centre.xz) + (a - 0.5) * 3.0;
	float wet = smoothstep(reach, reach - 1.6, d);
	float puddle = smoothstep(0.54, 0.60, a);
	float ring = fract(n(floor(p * 1.1) + 9.0) + TIME * 0.9);
	float ripple = puddle * smoothstep(0.05, 0.0, abs(length(fract(p * 1.1) - 0.5) - ring * 0.45)) * (1.0 - ring);
	vec3 mud = mix(vec3(0.150, 0.092, 0.058), vec3(0.235, 0.150, 0.095), fine);
	vec3 col = mix(mud, vec3(0.22, 0.27, 0.28), puddle) + ripple * 0.30;
	float green = smoothstep(grass, grass - 2.0, d);
	vec3 lawn = mix(vec3(0.060, 0.150, 0.045), vec3(0.160, 0.290, 0.070), fine * 0.6 + a * 0.4);
	ALBEDO = mix(col, lawn, green * (1.0 - puddle * 0.75));
	ROUGHNESS = mix(mix(0.55, 0.12, puddle), 0.9, green);
	SPECULAR = 0.2;
	ALPHA = wet * mix(0.70, 0.86, max(puddle, green));
}
