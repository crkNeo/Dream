shader_type canvas_item;
// 貼著地面炸開的衝擊波。可以是整圈，也可以只朝一個方向的扇形。
render_mode unshaded, blend_add;

uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float progress = 0.0;
uniform float reach = 96.0;
uniform float aim = 0.0;
uniform float half_angle = 4.0;
uniform float phase = 0.0;
// 1 往外炸，-1 往內吸。
uniform float flow = 1.0;
uniform float strength = 1.0;
// 1 時波前是愛心的形狀，尖端朝畫面下方。
uniform float heart = 0.0;
uniform vec3 deep = vec3(0.32, 0.10, 0.78);
uniform vec3 mid = vec3(0.66, 0.34, 1.0);
uniform vec3 hot = vec3(1.0, 0.93, 1.0);

varying vec2 local;

void vertex() {
	local = VERTEX;
}

float grain(vec2 p, int channel) {
	vec4 n = textureLod(noise_tex, p / 256.0, 0.0);
	return channel == 0 ? n.r : n.g;
}

void fragment() {
	vec2 at = floor(local) + 0.5;
	vec2 g = vec2(at.y + at.x * 0.5, at.y - at.x * 0.5);
	float r = length(g) / reach;
	float a = atan(g.y, g.x);
	float off = a - aim;
	off = abs(off - 6.28318 * floor((off + 3.14159) / 6.28318));
	float cone = 1.0 - smoothstep(half_angle - 0.12, half_angle + 0.03, off);
	// 沿著角度取兩圈雜訊，首尾才接得起來。
	vec2 around = vec2(cos(a), sin(a));
	float spike = grain(around * 26.0 + phase * 91.0, 0);
	float fine = grain(around * 70.0 + phase * 37.0, 1);
	float t = flow > 0.0 ? progress : 1.0 - progress;
	float front = (1.0 - pow(1.0 - t, 3.0)) * (0.72 + 0.34 * spike);
	if (heart > 0.5) {
		float tip = abs(a - 0.7854 - 6.28318 * floor((a - 0.7854 + 3.14159) / 6.28318));
		float shape = 0.74 + 0.36 * exp(-pow(tip / 0.30, 2.0)) + 0.24 * smoothstep(0.5, 2.1, tip) - 0.46 * smoothstep(2.35, 3.14, tip);
		front = (1.0 - pow(1.0 - t, 3.0)) * shape * (0.96 + 0.06 * spike);
	}
	float fade = flow > 0.0 ? pow(1.0 - progress, 1.2) : smoothstep(0.0, 0.25, progress) * (1.0 - smoothstep(0.85, 1.0, progress));
	float width = mix(0.16, 0.03, t);
	float power = (1.0 - smoothstep(0.0, width, abs(r - front))) * 1.5;
	// 放射狀的光刺，跟在波後面。
	float ray = smoothstep(0.52, 0.80, fine);
	float tail = step(r, front) * smoothstep(front * 0.25, front, r);
	power += ray * tail * 1.1;
	power += step(r, front) * (1.0 - smoothstep(0.0, 0.5, progress)) * 0.45;
	power *= fade * cone * strength;
	power = floor(power * 6.0 + fract(at.x * 0.5 + at.y * at.y * 0.75) * 0.9) / 6.0;
	vec3 color = mix(deep, mid, clamp(power * 1.5, 0.0, 1.0));
	color = mix(color, hot, clamp(power * 1.3 - 0.6, 0.0, 1.0));
	COLOR = vec4(color * clamp(power, 0.0, 1.3), 1.0);
}
