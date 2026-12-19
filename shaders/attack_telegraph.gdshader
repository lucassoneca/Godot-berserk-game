shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Crisp HD-2D ground attack telegraph: radial AoE ring with expanding fill OR directional charge lane with forward chevrons.
uniform vec4 base_color : source_color = vec4(0.95, 0.16, 0.14, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.56, 0.34, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float shape_mode = 0.0; // 0.0 = circle AoE, 1.0 = directional charge lane (local +Z)

void fragment() {
	vec2 q = (floor(UV * 48.0) + 0.5) / 48.0;
	vec2 p = q * 2.0 - 1.0;
	float alpha = 0.0;
	vec3 col = base_color.rgb;
	float pulse = 0.88 + 0.12 * sin(TIME * 14.0);

	if (shape_mode < 0.5) {
		float r = length(p);
		if (r > 1.0) {
			discard;
		}
		float a = atan(p.y, p.x);
		float outer = smoothstep(0.89, 0.95, r) * (1.0 - smoothstep(0.97, 1.0, r));
		float ticks = step(0.35, sin(a * 12.0 + TIME * 2.6)) * smoothstep(0.77, 0.84, r) * (1.0 - smoothstep(0.86, 0.90, r));
		float fill_edge = max(0.06, progress);
		float fill_mask = 1.0 - smoothstep(fill_edge - 0.06, fill_edge, r);
		float wave_ring = smoothstep(fill_edge - 0.09, fill_edge - 0.02, r) * fill_mask;
		float base_disc = 0.10 + 0.08 * progress;

		alpha = clamp(base_disc + fill_mask * (0.18 + 0.18 * progress) + wave_ring * 0.42 + outer * 0.70 + ticks * 0.34, 0.0, 0.78);
		col = mix(base_color.rgb, rim_color.rgb, clamp(outer * 0.75 + wave_ring * 0.75 + ticks * 0.45 + smoothstep(0.80, 1.0, progress) * 0.28, 0.0, 1.0));
	} else {
		// Directional lane along local +Z (UV.y: 0 near mob -> 1 at charge target)
		float edge_x = smoothstep(0.86, 0.96, abs(p.x));
		float edge_z = smoothstep(0.93, 0.99, abs(p.y));
		float border = max(edge_x, edge_z);
		// Forward-pointing chevrons (center leads ahead toward +Z as UV.y increases!)
		float chev_pos = fract(q.y * 4.2 + abs(p.x) * 0.75 - TIME * 2.4);
		float chevron = smoothstep(0.06, 0.14, chev_pos) * (1.0 - smoothstep(0.22, 0.30, chev_pos)) * (1.0 - edge_x);
		float sweep = 1.0 - smoothstep(progress - 0.08, progress + 0.02, q.y);
		float front_bar = smoothstep(progress - 0.09, progress - 0.01, q.y) * sweep;

		alpha = clamp(0.08 + sweep * (0.14 + 0.14 * progress) + border * 0.48 + chevron * (0.26 + 0.22 * progress) + front_bar * 0.32, 0.0, 0.68);
		col = mix(base_color.rgb, rim_color.rgb, clamp(border * 0.55 + chevron * 0.62 + front_bar * 0.80 + smoothstep(0.82, 1.0, progress) * 0.22, 0.0, 1.0));
	}

	ALBEDO = col * (0.98 + 0.25 * smoothstep(0.75, 1.0, progress)) * pulse;
	ALPHA = alpha;
}
