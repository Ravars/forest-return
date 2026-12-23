shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
#include "fx_common.gdshaderinc"
// Pulsing hex-leaf shell. `power` 0..1 opens it, `hit` flashes it, `shatter` 0..1 breaks it apart.
uniform vec4 color : source_color = vec4(0.173, 0.949, 0.702, 1.0);
uniform vec4 core : source_color = vec4(0.60, 1.0, 0.902, 1.0);
uniform float power = 0.0;
uniform float hit = 0.0;
uniform float shatter = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; VERTEX += NORMAL * shatter * 0.55; }
float hexd(vec2 p) { p = abs(p); return max(dot(p, vec2(0.5, 0.8660254)), p.x); }
void fragment() {
	vec2 u = vec2(atan(op.z, op.x) * 3.0 / 3.14159 * 2.0, op.y * 3.2);
	vec2 s = vec2(1.0, 1.7320508); vec2 h = s * 0.5; vec2 a = mod(u, s) - h; vec2 b = mod(u - h, s) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b; vec2 id = u - g; float d = hexd(g);
	float line = smoothstep(0.41, 0.45, d); float ink = smoothstep(0.375, 0.405, d) * (1.0 - line);
	float vein = (1.0 - smoothstep(0.012, 0.03, abs(g.x))) * step(d, 0.33);
	float fr = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	float pulse = 0.5 + 0.5 * sin(TIME * 5.0 - op.y * 4.0 + hash21(id) * 2.0);
	float keep = step(shatter * 1.05, hash21(id * 1.7) + 0.02);
	float open = smoothstep(0.0, 0.25, power * 1.3 - (1.0 - clamp(op.y, 0.0, 1.0)) * 0.0 - hash21(id) * 0.3);
	float v = clamp(line * (0.45 + 0.4 * pulse) + vein * 0.30 + fr * 0.55 + 0.06 + hit * 0.55, 0.0, 1.0);
	ALBEDO = mix(mix(color.rgb, core.rgb, clamp(line * pulse + hit, 0.0, 1.0)), INK, ink * 0.6);
	ALPHA = max(v, ink * 0.40) * open * keep * (1.0 - shatter);
}
