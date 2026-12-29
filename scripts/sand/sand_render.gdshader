shader_type canvas_item;

// Cozy Sand M5 — Compatibility / Android OpenGL ES 3.0 tactile granular sand shader.
// Preserves Dual-R8 zero-interleaving GPU performance and exact SandColorPalette chromatic fidelity,
// while adding subtle per-grain micro-relief, warm sunlight highlight, and deterministic grain sheen
// strictly on GPU (zero effect on deterministic SandSimulation physics).

uniform sampler2D shades_tex : filter_nearest, repeat_disable;
uniform sampler2D palette_tex : filter_nearest, repeat_disable;
uniform bool use_rg8_packed = false;
uniform vec2 grid_size = vec2(128.0, 128.0);

// Optional bottom outlet gate highlight (for legacy M0/M1 lab outlet mode)
uniform bool show_outlet_gate = false;
uniform bool outlet_open = false;
uniform vec2 outlet_x_range = vec2(0.0, 0.0);
uniform float outlet_y_row = 126.0;

void fragment() {
	vec2 grid_pos = UV * grid_size;
	vec2 cell_coord = floor(grid_pos);
	vec2 sub_uv = fract(grid_pos); // [0..1] inside individual sand grain
	vec2 snapped_uv = (cell_coord + vec2(0.5)) / grid_size;

	vec4 primary = texture(TEXTURE, snapped_uv);
	float cell_raw = primary.r;
	float shade_raw = use_rg8_packed ? primary.g : texture(shades_tex, snapped_uv).r;

	// Exact integer color ID decode (0..255)
	float cid_f = floor(cell_raw * 255.0 + 0.5);
	vec3 base_rgb = texture(palette_tex, vec2((cid_f + 0.5) / 256.0, 0.5)).rgb;

	if (cid_f > 0.5 && cid_f < 254.5) {
		// Density-adaptive grain relief: keeps 96x96 crisp and 192x192 / 288x288 ultra-fine without moire
		float density_t = clamp((grid_size.x - 96.0) / 192.0, 0.0, 1.0);
		float tone_amp = mix(0.080, 0.115, density_t);
		float bevel_amp = mix(1.0, 0.42, density_t);

		// 1. Grain-locked tonal variation (zero flicker as grain falls)
		float lvl = floor(shade_raw * 15.999) / 15.0;
		float grain_tone = 1.0 + (lvl * 2.0 - 1.0) * tone_amp;

		// 2. Subtle individual-grain rounded micro-bevel (top-left sunlit, bottom-right soft shade)
		vec2 centered = sub_uv - vec2(0.5);
		float radial = dot(centered, centered); // 0 at grain center, ~0.5 at corners
		float bevel = ((-centered.x - centered.y) * 0.075 - radial * 0.085) * bevel_amp;

		// 3. Soft sunlit quartz glints on top-percentile grains (locked to grain shade, never flickers)
		float glint_thresh = mix(0.91, 0.88, density_t);
		float glint = step(glint_thresh, shade_raw) * smoothstep(0.24, 0.0, radial) * mix(0.095, 0.135, density_t);

		base_rgb = clamp(base_rgb * (grain_tone + bevel) + vec3(glint), vec3(0.0), vec3(1.0));
	} else if (cid_f < 0.5) {
		// Warm paper-linen canvas background behind cleared sand
		float linen = sin(UV.x * 160.0) * sin(UV.y * 160.0) * 0.008;
		base_rgb = clamp(base_rgb + vec3(linen), vec3(0.0), vec3(1.0));
	} else if (cid_f >= 254.5) {
		// Subtle warm wood grain along solid frame border
		float wood = sin(cell_coord.x * 0.45 + cell_coord.y * 0.12) * 0.035;
		base_rgb = clamp(base_rgb + vec3(wood), vec3(0.0), vec3(1.0));
	}

	// Highlight bottom outlet gate visually when enabled (M0/M1 lab mode)
	if (show_outlet_gate && cell_coord.y > outlet_y_row + 0.5 && cell_coord.x >= outlet_x_range.x - 0.5 && cell_coord.x <= outlet_x_range.y + 0.5) {
		base_rgb = outlet_open ? vec3(1.0, 0.9725, 0.9412) : vec3(0.651, 0.541, 0.455);
	}

	COLOR = vec4(base_rgb, 1.0);
}
