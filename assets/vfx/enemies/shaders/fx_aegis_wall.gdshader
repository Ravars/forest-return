shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// The Aegis-Canister's riot-shield wall. UV is in metres: x across the wall, y up from the floor.
uniform vec4 color : source_color = vec4(0.251, 0.769, 1.0, 1.0);
uniform vec4 core : source_color = vec4(0.86, 0.98, 1.0, 1.0);
uniform vec2 size = vec2(3.5, 1.95);
uniform float power = 0.0;      // 0 = off, 1 = raised (grows from the floor)
uniform vec2 hit_uv = vec2(0.0, 1.0);
uniform float hit_age = 9.0;    // seconds since the last block
uniform float charge = 0.0;     // pulse wind-up
uniform float damage = 0.0;     // 0..1 cracks
uniform float shatter = 0.0;    // 0..1 breaks apart
varying vec2 uvm;
void vertex() {
	uvm = UV;
	float cell = hash21(floor(UV * 3.2));
	VERTEX += NORMAL * shatter * (0.5 + cell * 1.6);
	VERTEX.y -= shatter * shatter * cell * 1.2;
}
float hexd(vec2 p) { p = abs(p); return max(dot(p, vec2(0.5, 0.8660254)), p.x); }
void fragment() {
	vec2 u = uvm * 3.4;
	vec2 s = vec2(1.0, 1.7320508); vec2 h = s * 0.5; vec2 a = mod(u, s) - h; vec2 b = mod(u - h, s) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b; vec2 id = u - g; float d = hexd(g);
	float line = smoothstep(0.42, 0.455, d);
	float ink = smoothstep(0.375, 0.41, d) * (1.0 - line);
	// Rounded panel silhouette with a bright rim, so the edges of the wall are unmistakable.
	vec2 q = abs(vec2(uvm.x, uvm.y - size.y * 0.5)) - (size * 0.5 - 0.16);
	float box = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.16;
	float inside = 1.0 - smoothstep(-0.01, 0.01, box);
	float rim = smoothstep(-0.085, -0.055, box) * inside;
	float rim_ink = smoothstep(-0.13, -0.10, box) * (1.0 - rim) * inside;
	float scan = pow(0.5 + 0.5 * sin(uvm.y * 5.0 - TIME * 3.4), 6.0);
	float dist = distance(uvm, hit_uv);
	float ring = exp(-pow((dist - hit_age * 6.5) / 0.20, 2.0)) * exp(-hit_age * 4.0);
	float flash = exp(-dist * 2.2) * exp(-hit_age * 7.0);
	float crack_n = abs(vnoise(uvm * 2.6 + 3.7) - 0.5) + abs(vnoise(uvm * 6.1) - 0.5) * 0.35;
	float crack = (1.0 - smoothstep(0.015, 0.05, crack_n)) * step(0.05, damage);
	float bright = clamp(ring + flash + charge * (0.35 + 0.35 * sin(TIME * 38.0)), 0.0, 1.0);
	float grow = smoothstep(0.0, 0.12, power * 1.15 - uvm.y / size.y);
	float keep = step(shatter * 1.05, hash21(id * 1.7) + 0.02);
	float vis = 0.13 + line * (0.24 + 0.25 * scan) + rim * 0.9 + bright * 0.75 + crack * 0.8 * damage;
	vec3 col = mix(color.rgb, core.rgb, clamp(rim * 0.45 + bright + line * scan * 0.4 + crack, 0.0, 1.0));
	ALBEDO = mix(col, INK, clamp(max(ink * 0.25, rim_ink * 0.85) * (1.0 - bright), 0.0, 1.0));
	ALPHA = clamp(max(vis, rim_ink * 0.55), 0.0, 0.96) * inside * grow * keep * (1.0 - shatter);
}
