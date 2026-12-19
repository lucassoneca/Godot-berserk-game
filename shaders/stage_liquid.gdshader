shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Pixelated pools for the Midland stages: blood lake, swamp, sea, ice melt and lava.
uniform sampler2D noise_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 deep_color : source_color = vec4(0.10, 0.18, 0.24, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.22, 0.34, 0.40, 1.0);
uniform vec4 foam_color : source_color = vec4(0.76, 0.86, 0.90, 1.0);
uniform vec2 size = vec2(8.0, 8.0);
uniform float speed = 0.05;
uniform float glow = 0.0;
uniform float seed = 0.0;
uniform bool organic = true;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 grid = floor(world_pos.xz * 18.0) / 18.0;
	float shore = 0.0;
	if (organic) {
		vec2 p = (floor(UV * size * 12.0) + 0.5) / (size * 12.0) * 2.0 - 1.0;
		float a = atan(p.y, p.x);
		float edge = 0.93 + 0.035 * sin(a * 5.0 + seed) + 0.028 * sin(a * 9.0 + seed * 2.3);
		float r = length(p) / edge;
		if (r > 1.0) {
			discard;
		}
		shore = smoothstep(0.90 + 0.025 * sin(TIME * 1.6 + a * 6.0), 1.0, r);
	}
	float n1 = dot(texture(noise_tex, grid * 0.16 + vec2(TIME * speed, TIME * speed * 0.6)).rgb, vec3(0.333));
	float n2 = dot(texture(noise_tex, grid * 0.27 - vec2(TIME * speed * 0.7, -TIME * speed)).rgb, vec3(0.333));
	float n = clamp((n1 + n2 - 0.55) * 1.7, 0.0, 1.0);
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, n);
	col = mix(col, foam_color.rgb, smoothstep(0.80, 0.95, n) * 0.45 + shore * 0.55);
	ALBEDO = col;
	EMISSION = col * glow * (0.55 + n);
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	ALPHA = 0.95;
}
