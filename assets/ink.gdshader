shader_type canvas_item;

uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

// Keep the opaque pixel silhouettes without the translucent matte on the atlas.
void fragment() {
	if (COLOR.a < 0.65) {
		discard;
	}
	if (dissolve > 0.0) {
		// Fixed six-pixel cells disappear in the same order across redraws and pauses.
		vec2 cell = floor(FRAGCOORD.xy / 6.0);
		vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
		seed += dot(seed, seed.yzx + 33.33);
		float threshold = fract((seed.x + seed.y) * seed.z);
		if (threshold < dissolve) {
			discard;
		}
		if (threshold < dissolve + 0.22) {
			COLOR.rgb = vec3(1.0, 0.79, 0.27);
		}
	}
	COLOR.a = 1.0;
}
