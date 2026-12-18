shader_type canvas_item;

// Subtle HD-2D post-processing vignette & dark-fantasy color grading over the pixelated SubViewport
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.34;
uniform float vignette_softness : hint_range(0.1, 1.0) = 0.52;
uniform float rage_amount : hint_range(0.0, 1.0) = 0.0;
uniform float sanity_dread : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered * vec2(1.15, 1.0));
	float vig = smoothstep(0.36, 0.36 + vignette_softness, dist);

	// Base cool slate-black Berserk edge vignette
	vec3 edge_col = vec3(0.04, 0.05, 0.08);
	float alpha = vig * vignette_strength;

	// Crimson pulse when Berserker Rage or Low Sanity is active
	float blood_factor = max(rage_amount * 0.65, sanity_dread * 0.48);
	if (blood_factor > 0.01) {
		float pulse = 0.82 + 0.18 * sin(TIME * 7.5);
		edge_col = mix(edge_col, vec3(0.58, 0.07, 0.09), clamp(blood_factor * 1.4, 0.0, 1.0));
		alpha = max(alpha, vig * blood_factor * pulse);
	}

	COLOR = vec4(edge_col, clamp(alpha, 0.0, 0.85));
}
