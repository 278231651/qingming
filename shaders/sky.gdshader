shader_type canvas_item;
render_mode blend_mix;

// 青冥问道 —— 程序化远山云海背景（四层山脊 + 月 + 星 + 云海）

uniform vec3 sky_top : source_color = vec3(0.014, 0.028, 0.055);
uniform vec3 sky_mid : source_color = vec3(0.030, 0.078, 0.110);
uniform vec3 sky_low : source_color = vec3(0.060, 0.145, 0.160);
uniform vec3 moon_col : source_color = vec3(0.90, 0.95, 1.0);
uniform vec3 ridge_far : source_color = vec3(0.180, 0.290, 0.360);
uniform vec3 ridge_mid : source_color = vec3(0.095, 0.175, 0.235);
uniform vec3 ridge_near : source_color = vec3(0.045, 0.095, 0.135);
uniform vec3 ridge_front : source_color = vec3(0.018, 0.040, 0.060);
uniform vec3 mist_col : source_color = vec3(0.55, 0.72, 0.78);
uniform float aspect = 0.5625;
uniform float t = 0.0;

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
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

float ridge_line(float x, float seed, float freq, float amp, float base) {
	float n = fbm(vec2(x * freq + seed * 13.0, seed * 7.0));
	n = n * 0.80 + 0.40 * fbm(vec2(x * freq * 2.7 + seed * 31.0, seed * 3.0));
	return base - amp * (n - 0.33);
}

void fragment() {
	vec2 uv = UV;
	vec2 p = vec2(uv.x * aspect, uv.y);

	// —— 天色 ——
	vec3 col = mix(sky_top, sky_mid, smoothstep(0.0, 0.40, uv.y));
	col = mix(col, sky_low, smoothstep(0.34, 0.80, uv.y));

	// —— 星河 ——
	float milky = fbm(vec2(uv.x * 2.0 + uv.y * 1.6, uv.y * 3.0 - t * 0.002));
	col += vec3(0.10, 0.20, 0.30) * smoothstep(0.55, 0.95, milky) * smoothstep(0.55, 0.05, uv.y) * 0.22;

	// —— 星子 ——
	vec2 sp = uv * vec2(190.0 * aspect, 190.0);
	vec2 sid = floor(sp);
	float sh = hash21(sid);
	float star = step(0.9925, sh);
	float tw = 0.45 + 0.55 * sin(t * 1.4 + sh * 63.0);
	float sd = length(fract(sp) - 0.5);
	star *= smoothstep(0.34, 0.02, sd) * tw * smoothstep(0.68, 0.06, uv.y);
	col += vec3(0.78, 0.88, 1.0) * star * 0.9;

	// —— 月 ——
	vec2 moon_p = vec2(aspect * 0.195, 0.098);
	float mr = 0.032;
	float d = length(p - moon_p);
	float disc = smoothstep(mr, mr * 0.88, d);
	float limb = 1.0 - 0.55 * pow(clamp(d / mr, 0.0, 1.0), 2.0);
	float crat = fbm(p * 260.0) * 0.55 + fbm(p * 95.0) * 0.45;
	vec3 surf = mix(vec3(0.88, 0.92, 0.98), vec3(0.60, 0.68, 0.80), crat * 0.85);
	col += surf * disc * (0.42 + 0.58 * limb);
	col += moon_col * exp(-d * 11.0) * 0.26;
	col += moon_col * exp(-d * 46.0) * 0.30;

	// 掠过月前的一缕薄云
	float streak = smoothstep(0.62, 0.95, fbm(vec2(uv.x * 2.6 + t * 0.02, uv.y * 46.0)));
	col = mix(col, mist_col * 0.55, streak * 0.20
		* smoothstep(0.02, 0.09, uv.y) * smoothstep(0.26, 0.14, uv.y));

	// —— 灵气霞光 ——
	float aur = fbm(vec2(uv.x * 1.7 + t * 0.012, uv.y * 3.2 - t * 0.006));
	float aband = smoothstep(0.60, 0.92, aur) * smoothstep(0.04, 0.22, uv.y) * smoothstep(0.72, 0.30, uv.y);
	col += vec3(0.10, 0.34, 0.38) * aband * 0.22;

	// —— 四层远山 ——
	float h1 = ridge_line(uv.x, 1.0, 1.9, 0.26, 0.455);
	float h2 = ridge_line(uv.x, 2.0, 2.7, 0.23, 0.520);
	float h3 = ridge_line(uv.x, 3.0, 3.6, 0.20, 0.590);
	float h4 = ridge_line(uv.x, 4.0, 5.1, 0.17, 0.665);

	float m1 = smoothstep(h1 - 0.002, h1 + 0.002, uv.y);
	float m2 = smoothstep(h2 - 0.002, h2 + 0.002, uv.y);
	float m3 = smoothstep(h3 - 0.002, h3 + 0.002, uv.y);
	float m4 = smoothstep(h4 - 0.002, h4 + 0.002, uv.y);

	vec3 c1 = mix(ridge_far, sky_mid, 0.18);
	vec3 c2 = mix(ridge_mid, sky_mid, 0.10);
	vec3 c3 = mix(ridge_near, sky_mid, 0.05);

	col = mix(col, c1, m1 * 0.90);
	col = mix(col, c2, m2 * 0.94);
	col = mix(col, c3, m3 * 0.96);
	col = mix(col, ridge_front, m4);

	// 山脊微光
	col += vec3(0.20, 0.40, 0.46) * exp(-abs(uv.y - h1) * 150.0) * 0.55;
	col += vec3(0.14, 0.32, 0.38) * exp(-abs(uv.y - h2) * 190.0) * 0.45;
	col += vec3(0.08, 0.22, 0.28) * exp(-abs(uv.y - h3) * 240.0) * 0.35;

	// —— 云海 ——
	float cloud = fbm(vec2(uv.x * 2.4 + t * 0.014, uv.y * 7.0 - t * 0.005));
	float band = smoothstep(0.50, 0.84, cloud);
	float zone = smoothstep(0.48, 0.62, uv.y) * smoothstep(0.92, 0.60, uv.y);
	col = mix(col, mist_col, band * zone * 0.34);

	float mist2 = fbm(vec2(uv.x * 5.5 - t * 0.02, uv.y * 14.0));
	col = mix(col, mist_col * 1.1, smoothstep(0.58, 0.9, mist2) * smoothstep(0.60, 0.72, uv.y) * smoothstep(0.85, 0.66, uv.y) * 0.22);

	// —— 暗角与颗粒 ——
	vec2 vp = (uv - 0.5) * vec2(aspect, 1.0);
	float vig = smoothstep(0.80, 0.20, length(vp));
	col *= mix(0.55, 1.0, vig);
	col += (hash21(uv * vec2(733.0, 1291.0) + t) - 0.5) * 0.012;

	COLOR = vec4(col, 1.0);
}
