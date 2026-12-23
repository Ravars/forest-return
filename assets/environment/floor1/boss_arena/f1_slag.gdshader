shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Molten slag running along UV.y (metres from the furnace). `energy` 0 is cold crust, 1 roars.
uniform float energy = 0.35;
uniform float speed = 0.5;
uniform float width_scale = 2.0;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = vec2(UV.x * width_scale, UV.y * 1.6 - TIME * speed);
	float n = noise(p * 2.0) * 0.6 + noise(p * 5.0 + vec2(0.0, -TIME * speed)) * 0.4;
	float edge = smoothstep(0.0, 0.30, min(UV.x, 1.0 - UV.x));
	float h = n * 0.62 + energy * 0.55 - (1.0 - edge) * 0.30;
	vec3 c = mix(vec3(0.020, 0.012, 0.009), vec3(0.26, 0.022, 0.003), smoothstep(0.34, 0.42, h));
	c = mix(c, vec3(0.80, 0.10, 0.005), smoothstep(0.52, 0.57, h));
	c = mix(c, vec3(1.0, 0.36, 0.03), smoothstep(0.72, 0.77, h));
	ALBEDO = mix(c, vec3(1.0, 0.80, 0.36), smoothstep(0.92, 0.97, h));
}
