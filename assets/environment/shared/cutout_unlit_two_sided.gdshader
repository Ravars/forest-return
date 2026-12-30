shader_type spatial;
render_mode unshaded, cull_disabled;
// Stands in for a room's StandardMaterial3D and adds the see-through spot around the player. See WallCutout.
#include "cutout.gdshaderinc"
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float vertex_tint = 0.0;

varying vec3 world_spot;

void vertex() {
	world_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (!IN_SHADOW_PASS && is_cut(world_spot, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = albedo.rgb * texture(albedo_tex, UV).rgb * mix(vec3(1.0), COLOR.rgb, vertex_tint);

}
