shader_type spatial;
render_mode cull_disabled;
// Leaves: sway in the draught, and thin out when they stand between the camera and a player.
uniform vec3 player_spot = vec3(0.0, -50.0, 0.0);
uniform float sway = 0.045;
// Rare trees borrow the leaves of a common one in another colour; alpha is how much of it.
instance uniform vec4 recolor : source_color = vec4(1.0, 1.0, 1.0, 0.0);
varying vec3 world_spot;
varying float back;

void vertex() {
	world_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lift = clamp(VERTEX.y * 0.4, 0.0, 1.0);
	vec3 move = vec3(sin(TIME * 1.1 + world_spot.x * 0.9 + world_spot.y * 0.6), 0.0, cos(TIME * 0.9 + world_spot.z * 0.8 + world_spot.y * 0.5));
	VERTEX += (inverse(MODEL_MATRIX) * vec4(move, 0.0)).xyz * sway * lift;
}

void fragment() {
	vec3 to_player = player_spot + vec3(0.0, 1.0, 0.0) - CAMERA_POSITION_WORLD;
	float reach = length(to_player);
	vec3 along = to_player / reach;
	vec3 here = world_spot - CAMERA_POSITION_WORLD;
	float at = dot(here, along);
	float aside = length(here - along * at);
	float hide = (1.0 - smoothstep(0.9, 1.9, aside)) * step(at, reach - 0.7);
	// A checker of screen pixels: cheap, sorts correctly, and works on phones.
	vec2 cell = mod(floor(FRAGCOORD.xy), 2.0);
	float dither = (cell.x * 0.5 + abs(cell.x - cell.y) * 0.25) + 0.125;
	if (hide * 0.85 > dither) {
		discard;
	}
	float light = dot(COLOR.rgb, vec3(0.35, 0.5, 0.15));
	vec3 leaf = mix(COLOR.rgb, recolor.rgb * (0.35 + light * 1.3), recolor.a);
	ALBEDO = leaf * 1.05;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	BACKLIGHT = leaf * 0.35;
}
