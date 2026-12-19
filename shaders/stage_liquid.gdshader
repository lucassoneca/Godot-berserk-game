shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Animated pixel-art HD-2D liquids for Midland stages: blood lake, swamp, sea, ice melt and lava.
uniform sampler2D noise_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 deep_color : source_color = vec4(0.06, 0.14, 0.20, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.16, 0.30, 0.38, 1.0);
uniform vec4 foam_color : source_color = vec4(0.62, 0.74, 0.78, 1.0);
uniform vec2 size = vec2(8.0, 8.0);
uniform float speed = 0.04;
uniform float glow = 0.0;
uniform float seed = 0.0;
uniform bool organic = true;
uniform float mode_lava = 0.0; // 1.0 enables dark drifting basalt crust + molten cracks

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += vnoise(p) * a;
		p = p * 2.03 + vec2(17.1, 31.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Crisp world-space pixel-art texel grid (matches HD-2D aesthetic)
	vec2 grid = floor(world_pos.xz * 14.0) / 14.0;
	float shore = 0.0;
	float depth_fade = 0.5;
	float edge_alpha = 0.94;

	if (organic) {
		vec2 p = (floor(UV * size * 10.0) + 0.5) / (size * 10.0) * 2.0 - 1.0;
		float a = atan(p.y, p.x);
		float edge = 0.88
			+ 0.045 * sin(a * 3.0 + seed)
			+ 0.032 * sin(a * 5.0 - seed * 1.7)
			+ 0.022 * sin(a * 8.0 + seed * 2.9);
		float r = length(p) / edge;
		if (r > 1.0) {
			discard;
		}
		// Natural shallow-to-deep radial gradient + gentle wet shore rim (never a harsh neon outline!)
		depth_fade = clamp(1.0 - r * 0.72, 0.0, 1.0);
		float wave_wobble = 0.03 * sin(TIME * 1.4 + a * 5.0 + seed);
		shore = smoothstep(0.82 + wave_wobble, 0.97, r) * (1.0 - smoothstep(0.95, 1.0, r));
		edge_alpha = mix(0.95, 0.72, smoothstep(0.86, 1.0, r));
	}

	float t = TIME * speed * 5.0;
	vec2 uv1 = grid * 0.55 + vec2(t, t * 0.55) + vec2(seed, -seed * 0.7);
	vec2 uv2 = grid * 0.95 + vec2(-t * 0.65, t * 0.85) + vec2(-seed * 0.4, seed);
	float n1 = fbm(uv1);
	float n2 = fbm(uv2);
	// Mix with normalized noise_tex detail for crisp pixel grain
	vec3 tex_s = texture(noise_tex, grid * 0.14 + vec2(TIME * speed * 0.6, TIME * speed * 0.35)).rgb;
	float tex_v = clamp((dot(tex_s, vec3(0.333)) - 0.16) * 2.8, 0.0, 1.0);
	float ripples = clamp(n1 * 0.45 + n2 * 0.35 + tex_v * 0.25, 0.0, 1.0);

	// Step slightly into pixel-art bands for crisp HD-2D look
	float stepped = floor(ripples * 6.0) / 6.0;
	float mix_t = clamp(mix(stepped, 1.0 - depth_fade * 0.55, 0.35), 0.0, 1.0);

	vec3 col;
	float emit = 0.0;
	if (mode_lava > 0.5) {
		// Dark basalt crust islands floating over glowing magma cracks (no blown-out white-yellow!)
		float crust = smoothstep(0.28, 0.56, ripples);
		vec3 molten = mix(shallow_color.rgb, foam_color.rgb, smoothstep(0.55, 0.92, 1.0 - ripples));
		col = mix(molten, deep_color.rgb * 0.42, crust);
		col = mix(col, shallow_color.rgb * 0.85, shore * 0.30);
		emit = (1.0 - crust * 0.92) * glow * (0.72 + 0.28 * sin(TIME * 2.2 + n1 * 6.0));
	} else {
		col = mix(deep_color.rgb, shallow_color.rgb, mix_t);
		float crest = smoothstep(0.72, 0.88, ripples) * 0.38;
		col = mix(col, foam_color.rgb, clamp(crest + shore * 0.34, 0.0, 0.65));
		// Subtle wet darker bank edge right at the outer border
		if (organic) {
			vec2 p2 = UV * 2.0 - 1.0;
			float bank = smoothstep(0.84, 0.96, length(p2));
			col = mix(col, deep_color.rgb * 0.55, bank * 0.35);
		}
		emit = glow * (0.25 + ripples * 0.45);
	}

	ALBEDO = col;
	EMISSION = col * emit;
	ROUGHNESS = mode_lava > 0.5 ? 0.55 : 0.26;
	SPECULAR = mode_lava > 0.5 ? 0.20 : 0.55;
	ALPHA = edge_alpha;
}
