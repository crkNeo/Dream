shader_type canvas_item;
// 最後一道：亮處的光暈、四角壓暗、暗部偏藍亮部偏暖。
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float bloom = 1.0;
// 追擊時全場變暗，只留紅色預告和紫光。
uniform float veil = 0.0;
// 大招的瞬間，紅藍往兩邊錯開幾像素。
uniform float jolt = 0.0;

vec3 bright(vec2 uv, float level) {
	vec3 c = textureLod(screen_tex, uv, level).rgb;
	float peak = max(c.r, max(c.g, c.b));
	return c * smoothstep(0.5, 1.0, peak);
}

void fragment() {
	vec2 pixel = 1.0 / vec2(640.0, 360.0);
	vec3 color = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	vec3 plain = color;
	if (jolt > 0.01) {
		vec2 way = normalize(SCREEN_UV - 0.5 + 0.0001) * pixel * jolt;
		color.r = textureLod(screen_tex, SCREEN_UV + way, 0.0).r;
		color.b = textureLod(screen_tex, SCREEN_UV - way, 0.0).b;
	}
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float turn = float(i) * 0.7854;
		vec2 way = vec2(cos(turn), sin(turn)) * pixel;
		glow += bright(SCREEN_UV + way * 3.0, 1.0) * 0.05;
		glow += bright(SCREEN_UV + way * 8.0, 2.0) * 0.045;
		glow += bright(SCREEN_UV + way * 18.0, 3.0) * 0.035;
	}
	color = 1.0 - (1.0 - color) * (1.0 - glow * bloom * 0.5);
	float gray = dot(color, vec3(0.3, 0.55, 0.15));
	color = mix(vec3(gray), color, 1.1);
	color += (1.0 - smoothstep(0.0, 0.4, gray)) * vec3(-0.004, 0.0, 0.014);
	color = mix(color, color * color * (3.0 - 2.0 * color), 0.25);
	vec2 corner = (SCREEN_UV - 0.5) * vec2(1.05, 0.95);
	color *= 1.0 - smoothstep(0.32, 0.78, length(corner)) * 0.5;
	if (veil > 0.01) {
		float flat_gray = dot(color, vec3(0.3, 0.55, 0.15));
		float red = smoothstep(0.06, 0.18, plain.r - max(plain.g, plain.b) * 1.15);
		float violet = smoothstep(0.10, 0.30, min(plain.r, plain.b) - plain.g) * step(0.35, plain.b);
		float keep = clamp(max(red, violet) + smoothstep(0.80, 0.95, flat_gray), 0.0, 1.0);
		vec3 night = flat_gray * vec3(0.36, 0.27, 0.60);
		color = mix(color, mix(night, color, keep), veil);
	}
	COLOR = vec4(color, 1.0);
}
