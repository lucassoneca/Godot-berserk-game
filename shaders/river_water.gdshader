shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D water_base_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D water_flow_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 deep_tint : source_color = vec4(0.10, 0.18, 0.24, 0.92);
uniform vec4 foam_color : source_color = vec4(0.76, 0.86, 0.90, 0.80);
uniform vec2 uv_tiles = vec2(1.6, 12.6);
uniform float texels_per_tile = 56.0;
uniform float flow_speed = 0.22;
uniform bool is_waterfall = false;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	if (is_waterfall) {
		float ripple = sin(VERTEX.x * 2.8 + TIME * 4.5) * 0.035 + cos(VERTEX.y * 2.2 - TIME * 6.0) * 0.025;
		VERTEX.z += ripple;
	} else {
		float wave = sin(VERTEX.z * 1.4 + TIME * 2.2) * 0.028 + cos(VERTEX.x * 2.1 + TIME * 1.7) * 0.020;
		VERTEX.y += wave;
	}
}

void fragment() {
	// World-proportional square pixel grid (eliminates stretched rectangular stripes!)
	vec2 tiled_uv = UV * uv_tiles;
	vec2 q_uv = floor(tiled_uv * texels_per_tile) / texels_per_tile;

	if (is_waterfall) {
		vec2 f1 = q_uv + vec2(sin(q_uv.y * 3.0 + TIME * 2.5) * 0.02, -TIME * flow_speed);
		vec2 f2 = q_uv * vec2(1.4, 1.1) + vec2(0.31, -TIME * flow_speed * 1.38);

		vec3 base = texture(water_base_tex, f1 * 0.65).rgb;
		vec4 cur1 = texture(water_flow_tex, f1 * vec2(1.5, 0.9));
		vec4 cur2 = texture(water_flow_tex, f2 * vec2(2.2, 1.2));

		vec3 col = mix(base * 0.82, deep_tint.rgb * 1.35, 0.35);
		col = mix(col, foam_color.rgb, clamp(cur1.a * 0.62 + cur2.a * 0.45, 0.0, 0.85));

		// Smooth cascading foam ribbons (replaces chunky rectangular bars!)
		float sway = sin(q_uv.y * 3.5 - TIME * flow_speed * 2.2) * 0.25;
		float rib1 = pow(0.5 + 0.5 * sin((q_uv.x + sway * 0.12) * 22.0), 3.0);
		float rib2 = pow(0.5 + 0.5 * sin((q_uv.x * 1.7 - sway * 0.10) * 19.0 + 1.8), 4.0);
		float pulse = 0.65 + 0.35 * sin(q_uv.y * 6.0 - TIME * flow_speed * 6.0 + q_uv.x * 5.0);
		col = mix(col, foam_color.rgb, clamp((rib1 * 0.24 + rib2 * 0.20) * pulse, 0.0, 0.48));

		// Crest foam at top lip and splash mist where waterfall plunges into the river
		float top_lip = smoothstep(0.14, 0.0, UV.y);
		float bot_splash = smoothstep(0.76 + sin(UV.x * 20.0 + TIME * 4.5) * 0.035, 0.99, UV.y);
		col = mix(col, foam_color.rgb * 1.06, clamp(top_lip * 0.48 + bot_splash * 0.78, 0.0, 0.88));

		ALBEDO = col;
		ROUGHNESS = 0.24;
		METALLIC = 0.04;
		SPECULAR = 0.65;
		ALPHA = 0.94;
	} else {
		vec2 base_uv = q_uv;
		vec2 flow_uv1 = q_uv + vec2(sin(TIME * 0.65 + q_uv.y * 1.2) * 0.03, -TIME * flow_speed);
		vec2 flow_uv2 = q_uv * 1.35 + vec2(cos(TIME * 0.48 + q_uv.x * 1.5) * 0.035 + 0.37, -TIME * flow_speed * 0.64);

		vec3 bed = texture(water_base_tex, base_uv).rgb;
		vec4 cur1 = texture(water_flow_tex, flow_uv1);
		vec4 cur2 = texture(water_flow_tex, flow_uv2);

		vec3 col = mix(bed * 0.80, deep_tint.rgb, 0.38);
		col = mix(col, foam_color.rgb * 0.96, cur1.a * 0.46);
		col = mix(col, foam_color.rgb * 1.04, cur2.a * 0.26);

		// Organic shoreline edge foam along both riverbanks
		float edge = min(UV.x, 1.0 - UV.x);
		float ripple = sin(q_uv.y * 6.5 - TIME * 3.2) * 0.016 + cos(q_uv.y * 13.0 + TIME * 2.1) * 0.008;
		float shore_foam = smoothstep(0.085 + ripple, 0.012, edge);
		col = mix(col, foam_color.rgb, shore_foam * 0.52);

		// Fine square-pixel moonlight glints moving with current
		vec2 glint_cell = floor(flow_uv1 * 20.0);
		float sparkle = step(0.978, hash21(glint_cell + floor(TIME * 2.5) * 0.01));
		col += vec3(0.45, 0.62, 0.74) * sparkle * 0.22;

		ALBEDO = col;
		ROUGHNESS = 0.18;
		METALLIC = 0.06;
		SPECULAR = 0.78;
		ALPHA = 0.91;
	}
}
