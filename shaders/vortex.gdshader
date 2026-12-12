shader_type canvas_item;
render_mode blend_add;

// 灵海：旋转灵气臂 + 星云 + 金核

uniform vec3 col_a : source_color = vec3(0.30, 0.80, 0.95);
uniform vec3 col_b : source_color = vec3(1.0, 0.84, 0.50);
uniform float t = 0.0;
uniform float energy = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.1;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float mask = smoothstep(1.0, 0.50, r);

	float n = fbm(p * 2.4 + vec2(t * 0.05, -t * 0.04));
	float arms = pow(max(sin(a * 3.0 - r * 8.5 + t * 1.0), 0.0), 2.0) * smoothstep(1.0, 0.10, r);
	float fine = pow(max(sin(a * 9.0 + r * 22.0 - t * 2.0), 0.0), 10.0) * smoothstep(1.0, 0.40, r);
	float core = exp(-r * 4.0);
	float ring = exp(-abs(r - 0.86) * 40.0);
	float warm = pow(max(sin(a * 6.0 + r * 4.0 - t * 0.8), 0.0), 14.0) * smoothstep(0.95, 0.35, r);

	vec3 c = vec3(0.0);
	c += col_a * arms * 0.50;
	c += col_a * fine * 0.32;
	c += col_a * n * 0.18;
	c += col_b * core * 0.45;
	c += col_b * ring * 0.30;
	c += vec3(1.0, 0.70, 0.34) * warm * 0.38;

	float pulse = 0.88 + 0.12 * sin(t * 1.6);
	COLOR = vec4(c * energy * pulse, 1.0) * mask;
}
