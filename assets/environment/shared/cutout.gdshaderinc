// Thins out whatever stands between the camera and a player, in a checker of screen pixels:
// cheap, sorts correctly and works on phones. WallCutout moves the spots.
uniform vec3 player_spot = vec3(0.0, -500.0, 0.0);
uniform vec3 player_spot_b = vec3(0.0, -500.0, 0.0);
uniform vec3 view_spot = vec3(0.0, 500.0, 0.0);

float cut_near(vec3 here, vec3 spot) {
	vec3 to_player = spot + vec3(0.0, 0.9, 0.0) - view_spot;
	float reach = length(to_player);
	vec3 along = to_player / reach;
	vec3 from_view = here - view_spot;
	float at = dot(from_view, along);
	float aside = length(from_view - along * at);
	// Never the floor, and never what stands behind the player.
	return (1.0 - smoothstep(1.5, 2.7, aside)) * step(at, reach - 0.8) * smoothstep(0.35, 0.8, here.y - spot.y);
}

bool is_cut(vec3 here, vec2 pixel) {
	float hide = max(cut_near(here, player_spot), cut_near(here, player_spot_b));
	vec2 cell = mod(floor(pixel), 2.0);
	float dither = cell.x * 0.5 + abs(cell.x - cell.y) * 0.25 + 0.125;
	return hide * 0.85 > dither;
}
