// Shared helpers for the Harvester's effects (GL Compatibility safe: no screen/depth reads).
const vec3 INK = vec3(0.0078, 0.0070, 0.0058);
float hv_hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float hv_noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv_hash(i), hv_hash(i + vec2(1.0, 0.0)), f.x), mix(hv_hash(i + vec2(0.0, 1.0)), hv_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// Three flat bands of fire, from dark crust to white-hot.
vec3 fire_ramp(float h) {
	vec3 c = mix(vec3(0.045, 0.006, 0.002), vec3(0.62, 0.035, 0.002), smoothstep(0.22, 0.26, h));
	c = mix(c, vec3(1.0, 0.16, 0.0), smoothstep(0.42, 0.46, h));
	c = mix(c, vec3(1.0, 0.50, 0.04), smoothstep(0.62, 0.66, h));
	return mix(c, vec3(1.0, 0.88, 0.48), smoothstep(0.82, 0.87, h));
}
