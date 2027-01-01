shader_type canvas_item;
// Darkness over the whole screen with a soft hole around each player.

uniform vec2 screen = vec2(1920.0, 1080.0);
uniform vec2 first = vec2(960.0, 540.0);
uniform vec2 second = vec2(-9999.0);
uniform float radius = 420.0;
uniform float strength = 0.0;

// The camera looks down at an angle, so a circle on the floor is flatter on the screen.
float lit(vec2 at, vec2 who) {
	return 1.0 - smoothstep(0.72, 1.12, length((at - who) * vec2(1.0, 1.45)) / radius);
}

void fragment() {
	vec2 at = UV * screen;
	COLOR = vec4(0.02, 0.025, 0.03, strength * (1.0 - max(lit(at, first), lit(at, second))));
}
