shader_type canvas_item;

// Keep the opaque pixel silhouettes without the translucent matte on the atlas.
void fragment() {
	if (COLOR.a < 0.65) {
		discard;
	}
	COLOR.a = 1.0;
}
