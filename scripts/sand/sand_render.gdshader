shader_type canvas_item;

// Cozy Sand M1.2 — Compatibility / Android OpenGL ES 3.0 granular sand shader.
// Supports Dual-R8 (TEXTURE = cells R8, shades_tex = shades R8) with zero CPU interleaving,
// as well as packed RG8 (TEXTURE.r = cells, TEXTURE.g = shades) for comparative benchmarking.

uniform sampler2D shades_tex : filter_nearest, repeat_disable;
uniform sampler2D palette_tex : filter_nearest, repeat_disable;
uniform bool use_rg8_packed = false;
uniform vec2 grid_size = vec2(128.0, 128.0);

// Optional bottom outlet gate highlight (for legacy M0 outlet mode)
uniform bool show_outlet_gate = false;
uniform bool outlet_open = false;
uniform vec2 outlet_x_range = vec2(0.0, 0.0);
uniform float outlet_y_row = 126.0;

void fragment() {
	// Snap UV to exact texel center for crisp nearest sampling without drift
	vec2 cell_coord = floor(UV * grid_size);
	vec2 snapped_uv = (cell_coord + vec2(0.5)) / grid_size;

	vec4 primary = texture(TEXTURE, snapped_uv);
	float cell_raw = primary.r;
	float shade_raw = use_rg8_packed ? primary.g : texture(shades_tex, snapped_uv).r;

	// Exact integer color ID decode (0..255)
	float cid_f = floor(cell_raw * 255.0 + 0.5);
	vec3 base_rgb = texture(palette_tex, vec2((cid_f + 0.5) / 256.0, 0.5)).rgb;

	// Stable grain-locked subtle luminance variation (-6.5% to +6.5%) for sand particles only
	if (cid_f > 0.5 && cid_f < 254.5) {
		float lvl = floor(shade_raw * 15.999) / 15.0;
		float factor = 1.0 + (lvl * 2.0 - 1.0) * 0.065;
		base_rgb = clamp(base_rgb * factor, vec3(0.0), vec3(1.0));
	}

	// Highlight bottom outlet gate visually when enabled
	if (show_outlet_gate && cell_coord.y > outlet_y_row + 0.5 && cell_coord.x >= outlet_x_range.x - 0.5 && cell_coord.x <= outlet_x_range.y + 0.5) {
		base_rgb = outlet_open ? vec3(1.0, 0.9725, 0.9412) : vec3(0.651, 0.541, 0.455);
	}

	COLOR = vec4(base_rgb, 1.0);
}
