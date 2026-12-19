shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Expanding HD-2D ground shockwave / arcane ritual circle shader.
uniform vec4 core_color : source_color = vec4(1.0, 0.72, 0.36, 1.0);
uniform vec4 edge_color : source_color = vec4(0.85, 0.16, 0.14, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float mode_rune = 0.0; // 0.0 = expanding impact shockwave ring, 1.0 = rotating arcane/summon sigil

void fragment() {
	vec2 q = (floor(UV * 44.0) + 0.5) / 44.0;
	vec2 p = q * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.y, p.x);

	if (mode_rune > 0.5) {
		// Rotating dark-fantasy arcane / summoning ritual circle
		float fade = sin(clamp(progress, 0.0, 1.0) * 3.14159);
		float rot1 = a + TIME * 1.8;
		float rot2 = a - TIME * 1.2;
		float r_outer = smoothstep(0.84, 0.90, r) * (1.0 - smoothstep(0.95, 1.0, r));
		float r_inner = smoothstep(0.54, 0.60, r) * (1.0 - smoothstep(0.64, 0.70, r));
		float glyphs = step(0.25, sin(rot1 * 10.0)) * smoothstep(0.66, 0.72, r) * (1.0 - smoothstep(0.80, 0.85, r));
		// Star / geometric sigil lines inside inner circle
		float star = smoothstep(0.78, 0.94, abs(cos(rot2 * 3.0))) * (1.0 - smoothstep(0.55, 0.62, r)) * smoothstep(0.14, 0.24, r);
		float core = (1.0 - smoothstep(0.0, 0.28, r)) * 0.45;
		float mask = clamp(r_outer * 0.95 + r_inner * 0.80 + glyphs * 0.75 + star * 0.55 + core, 0.0, 1.0);
		if (mask < 0.08) {
			discard;
		}
		vec3 col = mix(edge_color.rgb, core_color.rgb, clamp(r_outer * 0.5 + glyphs * 0.7 + core * 1.4, 0.0, 1.0));
		ALBEDO = col * 1.35;
		ALPHA = mask * fade * 0.86;
	} else {
		// Expanding violent impact shockwave ring with jagged dust/fire fringe
		float expand = 0.14 + progress * 0.84;
		float jagged = 0.045 * sin(a * 9.0 + progress * 4.0) + 0.025 * sin(a * 17.0 - progress * 6.0);
		float thickness = mix(0.24, 0.09, progress);
		float d = abs(r - (expand + jagged));
		float ring = 1.0 - smoothstep(thickness * 0.35, thickness, d);
		float inner_ring = (1.0 - smoothstep(0.02, 0.07, abs(r - expand * 0.62))) * (1.0 - progress) * 0.55;
		float fade = 1.0 - smoothstep(0.45, 1.0, progress);
		float mask = clamp((ring + inner_ring) * fade, 0.0, 1.0);
		if (mask < 0.06) {
			discard;
		}
		float hot = 1.0 - smoothstep(0.0, thickness * 0.55, d);
		vec3 col = mix(edge_color.rgb, core_color.rgb, clamp(hot * 0.9 + (1.0 - progress) * 0.3, 0.0, 1.0));
		ALBEDO = col * 1.4;
		ALPHA = mask * 0.92;
	}
}
