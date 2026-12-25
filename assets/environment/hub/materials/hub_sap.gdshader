shader_type spatial;
render_mode unshaded;
// Light that climbs through the bark. `power` follows how alive the hub is.
uniform float power : hint_range(0.0, 3.0) = 1.0;
varying float high;

void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float beat = 0.5 + 0.5 * sin(high * 1.4 - TIME * 1.7);
	ALBEDO = COLOR.rgb * (0.45 + 0.75 * pow(beat, 3.0)) * power;
}
