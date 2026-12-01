shader_type canvas_item;
// Turns autumn (orange / yellow / red) foliage into cherry-blossom pink.
// Darker browns (trunks, branches) are left alone.

uniform float target_hue : hint_range(0.0, 1.0) = 0.94;
uniform float min_value : hint_range(0.0, 1.0) = 0.38;
uniform float min_saturation : hint_range(0.0, 1.0) = 0.3;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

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
	vec4 col = COLOR; // already texture * modulate
	vec3 hsv = rgb2hsv(col.rgb);
	bool warm = hsv.x < 0.17 || hsv.x > 0.95;
	if (warm && hsv.z > min_value && hsv.y > min_saturation) {
		// remap brightness into a soft blossom range: bright = pale pink, dark = mauve
		float t = clamp((hsv.z - min_value) / (1.0 - min_value), 0.0, 1.0);
		float v = mix(0.46, 1.0, t);
		float sat = mix(0.40, 0.13, t);
		vec3 pink = hsv2rgb(vec3(target_hue, sat, v));
		col.rgb = mix(col.rgb, pink, strength);
	}
	COLOR = col;
}
