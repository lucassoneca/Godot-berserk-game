shader_type spatial;
render_mode depth_draw_opaque, cull_back;

// Organic Bayer-dithered pixel-art ground patches & worn paths so terrain blends without hard polygon seams.
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float uv_scale = 0.28;
uniform float seed = 0.0;
uniform float softness = 0.32;
uniform float roughness_val = 0.95;
uniform float shape_mode = 0.0; // 0.0 = organic blob oval, 1.0 = feathered path strip along local Z

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float bayer4(vec2 px) {
	int x = int(mod(floor(px.x), 4.0));
	int y = int(mod(floor(px.y), 4.0));
	int idx = y * 4 + x;
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[idx]) + 0.5) / 16.0;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// World-space organic edge perturbation (snapped to pixel-art ground grid)
	vec2 wgrid = floor(world_pos.xz * 12.0) / 12.0;
	float n = vnoise(wgrid * 0.9 + vec2(seed, seed * 1.7)) * 0.65
		+ vnoise(wgrid * 2.1 - vec2(seed * 1.3, seed * 0.4)) * 0.35;

	float dist;
	if (shape_mode > 0.5) {
		// Capsule-shaped worn trail: soft rounded ends & organically wavy sides
		float dx = abs(p.x);
		float dz = max(0.0, abs(p.y) - 0.62) / 0.38;
		dist = max(dx, length(vec2(dx, dz)));
	} else {
		float a = atan(p.y, p.x);
		float wobble = 0.86 + 0.09 * sin(a * 3.0 + seed) + 0.06 * sin(a * 5.0 - seed * 1.9);
		dist = length(p) / wobble;
	}

	float edge = dist + (n - 0.5) * 0.28;
	float mask = 1.0 - smoothstep(1.0 - softness, 1.0, edge);
	float thresh = bayer4(world_pos.xz * 14.0);
	if (mask <= thresh) {
		discard;
	}

	vec3 tex_col = texture(albedo_tex, world_pos.xz * uv_scale).rgb * tint.rgb;
	// Subtle darker outer rim for natural soil integration
	float rim = smoothstep(0.65, 1.0, edge);
	ALBEDO = mix(tex_col, tex_col * 0.86, rim * 0.35);
	ROUGHNESS = roughness_val;
	SPECULAR = 0.12;
}
