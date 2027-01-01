shader_type spatial;
// The slabs of the home. `life_map` holds how alive each spot is (r = moss, g = bare earth) and where there is a floor
// at all (b), painted by HubLife.
uniform sampler2D slabs : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slabs_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D moss : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D life_map : repeat_disable, filter_linear;
uniform vec4 area = vec4(-60.0, -16.0, 108.0, 56.0); // x, z, width, depth
varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	NORMAL = vec3(0.0, 1.0, 0.0);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 slab = texture(slabs, ground / 16.0).rgb;
	vec3 green = texture(moss, ground / 5.0).rgb;
	vec3 broad = texture(moss, ground / 21.0).rgb;
	vec3 life = texture(life_map, (ground - area.xy) / area.zw).rgb;
	float slab_light = dot(slab, vec3(0.333));
	// Moss creeps along the dark seams first, then covers the slabs.
	float cover = smoothstep(0.32, 0.62, life.r + (0.22 - slab_light) * 0.9 + (broad.g - 0.32) * 1.1 + (green.g - 0.32) * 0.4);
	vec3 earth = mix(vec3(0.10, 0.065, 0.04), vec3(0.20, 0.135, 0.08), green.r * 1.6);
	float dug = smoothstep(0.35, 0.65, life.g + (green.g - 0.32) * 0.6);
	vec3 color = slab * mix(0.86, 1.12, smoothstep(0.20, 0.40, broad.g));
	color = mix(color, earth, dug);
	color = mix(color, green * mix(0.8, 1.2, smoothstep(0.2, 0.42, broad.g)), cover);
	ALBEDO = color * smoothstep(0.1, 0.6, life.b);
	NORMAL_MAP = mix(texture(slabs_normal, ground / 16.0).rgb, vec3(0.5, 0.5, 1.0), max(cover, dug) * 0.7);
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = mix(0.8, 0.95, cover);
	SPECULAR = 0.3;
}
