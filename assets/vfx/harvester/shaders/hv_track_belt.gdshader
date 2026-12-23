shader_type spatial;
render_mode cull_back;
// Runs the modelled track links around their stadium-shaped belt. `phase` is metres travelled.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float roughness = 0.8;
uniform float metallic = 0.2;
uniform float phase = 0.0;
const float H = 0.78;   // half length of the straight run
const float R = 0.40;   // radius of the turns
void vertex() {
	vec2 p = VERTEX.zy;
	float straight = 2.0 * H; float bend = PI * R;
	float s; float n; float a0;
	if (abs(p.x) <= H) {
		if (p.y > 0.0) { s = p.x + H; n = p.y - R; a0 = 0.0; }
		else { s = straight + bend + (H - p.x); n = -p.y - R; a0 = PI; }
	} else if (p.x > 0.0) {
		vec2 q = p - vec2(H, 0.0); float a = atan(q.x, q.y); s = straight + a * R; n = length(q) - R; a0 = a;
	} else {
		vec2 q = p + vec2(H, 0.0); float a = atan(-q.x, -q.y); s = 2.0 * straight + bend + a * R; n = length(q) - R; a0 = PI + a;
	}
	s = mod(s + phase, 2.0 * (straight + bend));
	float a1; vec2 o;
	if (s < straight) { a1 = 0.0; o = vec2(s - H, 0.0); }
	else if (s < straight + bend) { a1 = (s - straight) / R; o = vec2(H, 0.0); }
	else if (s < 2.0 * straight + bend) { a1 = PI; o = vec2(H - (s - straight - bend), 0.0); }
	else { a1 = PI + (s - 2.0 * straight - bend) / R; o = vec2(-H, 0.0); }
	VERTEX.zy = o + vec2(sin(a1), cos(a1)) * (R + n);
	float d = a1 - a0; float c = cos(d); float k = sin(d);
	NORMAL.zy = vec2(NORMAL.z * c + NORMAL.y * k, -NORMAL.z * k + NORMAL.y * c);
}
void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb; ROUGHNESS = roughness; METALLIC = metallic;
}
