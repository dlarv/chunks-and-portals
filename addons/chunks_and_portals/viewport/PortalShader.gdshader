//THIS SHADER MUST BE APPLIED TO A QUAD (MeshInstance) WITH A SIZE OF (2, 2)
//Extra Cull Margin on the quad should be turned up all the way!

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D camera;

void fragment() {
	ALBEDO = texture(camera, SCREEN_UV).rgb;
}
