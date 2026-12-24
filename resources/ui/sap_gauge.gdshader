shader_type canvas_item;
// A glass tube with moving sap. `size` is the pixel size of the rect, so the ends stay round at any width.
uniform vec2 size = vec2(360.0, 34.0);
uniform float level : hint_range(0.0, 1.0) = 1.0;
uniform float ghost : hint_range(0.0, 1.0) = 1.0;
uniform vec4 sap : source_color = vec4(0.45, 0.85, 0.25, 1.0);
uniform vec4 ghost_color : source_color = vec4(1.0, 0.86, 0.62, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float alarm : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

// Round at the top right and bottom left, nicked at the other two corners, like every plate.
float leaf_box(vec2 p, vec2 half_size, float r, float cut) {
	bool is_round = p.x * p.y < 0.0;
	vec2 q = abs(p) - half_size;
	if (is_round) { q += r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
	return max(max(q.x, q.y), (q.x + q.y + cut) * 0.7071);
}

void fragment() {
	vec2 px = UV * size;
	vec2 c = px - size * 0.5;
	float h = size.y;
	float d = leaf_box(c, size * 0.5 - 1.0, h * 0.48, h * 0.16);
	float inner = leaf_box(c, size * 0.5 - 5.0, h * 0.36, h * 0.10);
	float body = clamp(0.5 - d, 0.0, 1.0);
	float glass = clamp(0.5 - inner, 0.0, 1.0);
	float y = UV.y;

	vec3 col = mix(vec3(0.045, 0.05, 0.035), vec3(0.11, 0.12, 0.085), y);
	// lost health, still draining
	float ghost_x = ghost * (size.x - 10.0) + 5.0;
	col = mix(col, ghost_color.rgb * (1.05 - 0.4 * y), clamp(ghost_x - px.x, 0.0, 1.0) * step(level + 0.001, ghost) * 0.9);
	// the sap and its restless surface
	float wave = sin(y * 7.0 + TIME * 3.2) * 1.6 + sin(y * 13.0 - TIME * 4.1) * 0.8;
	float edge = level * (size.x - 10.0) + 5.0 + wave * step(0.002, level) * step(level, 0.998);
	float in_sap = clamp(edge - px.x, 0.0, 1.0) * step(0.001, level);
	vec3 liquid = mix(sap.rgb * 1.18, sap.rgb * 0.52, smoothstep(0.1, 1.0, y));
	float swirl = sin(px.x * 0.035 - TIME * 0.8 + sin(px.x * 0.011 + y * 4.0) * 2.0);
	liquid *= 1.0 + 0.10 * swirl;
	vec2 cell = vec2(px.x / h * 1.6 + TIME * 0.12, y * 1.6 + TIME * 0.35);
	vec2 id = floor(cell);
	vec2 at = fract(cell) - 0.5 - (vec2(hash(id), hash(id + 7.0)) - 0.5) * 0.6;
	float bubble = smoothstep(0.13, 0.08, length(at)) * step(0.62, hash(id + 3.0));
	liquid += bubble * 0.16;
	liquid += smoothstep(7.0, 0.0, edge - px.x) * 0.35;
	liquid *= 1.0 + alarm * (0.25 + 0.25 * sin(TIME * 7.0));
	col = mix(col, liquid, in_sap);
	col += flash * 0.55;
	// glass: a sheen near the top, a dark lip below
	col += smoothstep(0.10, 0.0, abs(y - 0.24)) * 0.20 * (0.4 + 0.6 * in_sap);
	col *= 1.0 - 0.35 * smoothstep(0.75, 1.0, y);
	vec3 rim_color = mix(vec3(0.055, 0.06, 0.04), vec3(0.85, 0.14, 0.22), alarm * (0.6 + 0.4 * sin(TIME * 7.0)));
	COLOR = vec4(mix(rim_color, col, glass), body) * COLOR.a;
	COLOR.rgb = mix(rim_color, col, glass);
}
