shader_type canvas_item;

uniform float fade_out : hint_range(0.0, 1.0) = 0.0;
uniform float rupture : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

// Keep the atlas matte cutoff independent of the opacity of a drawn afterimage.
varying float opacity;

void vertex() {
	opacity = COLOR.a;
}

void fragment() {
	if (COLOR.a < 0.65 * opacity) {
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
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.91, 0.65), rupture);
	COLOR.a = opacity * (1.0 - fade_out);
}
