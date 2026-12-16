shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 contact;
uniform float push;
uniform float monochrome;

void fragment() {
	// Keep the contact in frame even when the finishing hit is against an edge.
	vec2 uv = mix(SCREEN_UV, contact, push);
	vec3 color = textureLod(scene, uv, 0.0).rgb;
	float luma = dot(color, vec3(0.299, 0.587, 0.114));
	float ink = smoothstep(0.16, 0.77, luma);
	COLOR = vec4(mix(color, vec3(ink), monochrome), 1.0);
}
