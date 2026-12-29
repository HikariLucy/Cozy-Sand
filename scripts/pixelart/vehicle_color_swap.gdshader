shader_type canvas_item;

// Cozy Sand — GPU Hue-Selective Vehicle Paint Recolor Shader (gl_compatibility + Android).
// Preserves 100% of PixelLab's handcrafted shading, specular highlights, dark cocoa outlines,
// cyan glass windshields, cream roof trim, chrome bumpers, headlights, wooden cargo bed, and rubber tires,
// while smoothly recoloring ONLY the cherry-red painted chassis metal to any exact SandColorPalette color!

// NOTE: Intentionally omit `: source_color` so Godot gl_compatibility passes the exact sRGB
// SandColorPalette color straight to this 2D CanvasItem shader (matching TEXTURE's sRGB space
// without double-gamma darkening!).
uniform vec4 target_color = vec4(0.95, 0.25, 0.42, 1.0);
uniform float recolor_strength : hint_range(0.0, 1.0) = 1.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.01) {
		COLOR = vec4(0.0);
	} else {
		vec3 hsv = rgb2hsv(tex.rgb);
		// Detect cherry-red / magenta-red painted vehicle chassis (excluding warm tan wood hue ~0.08..0.13,
		// cyan glass hue ~0.52, dark outlines val < 0.14, and neutral chrome/tires sat < 0.26).
		float dist_red = min(hsv.x, 1.0 - hsv.x);
		float hue_mask = 1.0 - smoothstep(0.052, 0.095, dist_red);
		float sat_mask = smoothstep(0.26, 0.42, hsv.y);
		float val_mask = smoothstep(0.13, 0.22, hsv.z);
		float paint_mask = hue_mask * sat_mask * val_mask * recolor_strength;

		if (paint_mask > 0.001) {
			vec3 tgt_hsv = rgb2hsv(target_color.rgb);
			// Map PixelLab red brightness cleanly onto vibrant target SandColorPalette brightness
			float rel_v = clamp(hsv.z / 0.68, 0.36, 1.24);
			float new_v = clamp(tgt_hsv.z * rel_v, 0.24, 1.0);
			float hi_boost = smoothstep(0.84, 1.0, hsv.z) * 0.24;
			float new_s = clamp(tgt_hsv.y * mix(0.92, 1.12, hsv.y) * (1.0 - hi_boost), 0.12, 1.0);
			vec3 recolored = hsv2rgb(vec3(tgt_hsv.x, new_s, new_v));
			tex.rgb = mix(tex.rgb, recolored, paint_mask);
		}
		COLOR = tex;
	}
}
