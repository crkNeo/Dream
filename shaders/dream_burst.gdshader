shader_type canvas_item;
// 貼著地面炸開的衝擊波。可以是整圈，也可以只朝一個方向的扇形。
// 底下的地面會先壓暗一點，站在路燈下才看得出顏色，不會糊成一片白。
render_mode unshaded, blend_premul_alpha;

// 每樣東西炸開的樣子不一樣，塗成同一個顏色也分得出來。
const int SPIKE = 0; // 光刺
const int SOUND = 1; // 聲音：一圈一圈的細線
const int SPLASH = 2; // 液體：一坨一坨往外甩
const int DUST = 3; // 重物落地：厚厚一圈塵
const int SHARD = 4; // 碎玻璃：一片一片的尖角

uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform int style = 0;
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
// 大於 0 時在圈上畫幾個刻度，鐘面用。
uniform float ticks = 0.0;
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

float line(float gap, float wide) {
	return 1.0 - smoothstep(0.0, wide, abs(gap));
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
	float slow = grain(around * 9.0 + phase * 53.0, 0);
	float t = flow > 0.0 ? progress : 1.0 - progress;
	float ease = 1.0 - pow(1.0 - t, 3.0);
	float late = 1.0 - pow(1.0 - clamp(t * 1.25 - 0.25, 0.0, 1.0), 2.4);
	float fade = flow > 0.0 ? pow(1.0 - progress, 1.2) : smoothstep(0.0, 0.25, progress) * (1.0 - smoothstep(0.85, 1.0, progress));
	float power = 0.0;
	if (heart > 0.5) {
		float tip = abs(a - 0.7854 - 6.28318 * floor((a - 0.7854 + 3.14159) / 6.28318));
		float shape = 0.74 + 0.36 * exp(-pow(tip / 0.30, 2.0)) + 0.24 * smoothstep(0.5, 2.1, tip) - 0.46 * smoothstep(2.35, 3.14, tip);
		float front = ease * shape * (0.97 + 0.04 * spike);
		power = line(r - front, mix(0.13, 0.03, t)) * 1.25;
		// 後面跟著第二顆小的，像心跳。
		power += line(r - late * shape * 0.72, 0.035) * 0.8;
		power += step(r, front) * smoothstep(front * 0.45, front, r) * step(0.56, fine) * 0.4;
		power += step(r, front) * (1.0 - smoothstep(0.0, 0.4, progress)) * 0.3;
	} else if (style == SOUND) {
		float front = ease * (0.995 + 0.005 * sin(a * 23.0 + phase * 30.0));
		for (int i = 0; i < 4; i++) {
			float ripple = front - float(i) * (0.05 + 0.10 * t);
			power += line(r - ripple, i == 0 ? 0.045 : 0.02) * (1.15 - 0.24 * float(i)) * step(0.02, ripple);
		}
		// 圈和圈之間是斷斷續續的短線，像震動的線條。
		float dash = step(0.55, fract(a * 36.0 / 6.28318)) * step(0.45, spike);
		power += dash * line(r - front * 0.8, 0.05) * 0.6;
		power += step(r, front) * (1.0 - smoothstep(0.0, 0.35, progress)) * 0.28;
		if (ticks > 0.0) {
			float hour = abs(fract(a / 6.28318 * ticks + 0.5) - 0.5) / ticks * 6.28318 * r * reach;
			float big = step(abs(fract(a / 6.28318 * 4.0 + 0.5) - 0.5), 0.09);
			float inner = front * (0.74 - big * 0.14);
			power += step(hour, 1.3 + big) * step(r, front * 0.9) * step(inner, r) * 1.2;
		}
	} else if (style == SPLASH) {
		float lobe = 0.5 + 0.62 * pow(slow, 1.6) + 0.12 * spike;
		float front = ease * lobe;
		power = line(r - front, mix(0.12, 0.045, t)) * 1.2;
		power += step(r, front) * smoothstep(front * 0.35, front, r) * step(0.42, slow) * 0.35;
		float bead = step(0.80, grain(g * 0.7 + phase * 40.0, 1));
		power += bead * line(r - front * 1.12 - 0.04, 0.10) * 1.1;
		power += step(r, front) * (1.0 - smoothstep(0.0, 0.4, progress)) * 0.35;
	} else if (style == DUST) {
		float front = ease * (0.86 + 0.2 * slow);
		float cloud = grain(g * 0.6 + around * progress * -60.0 + phase * 70.0, 0);
		float thick = smoothstep(front - 0.34, front - 0.05, r) * (1.0 - smoothstep(front - 0.02, front + 0.05, r));
		power = thick * smoothstep(0.3, 0.72, cloud) * 0.95;
		power += line(r - front, mix(0.08, 0.02, t)) * (0.35 + 0.8 * step(0.5, spike));
		power += line(r - late * 0.62, 0.025) * 0.5 * step(0.4, fine);
		power += step(r, front) * (1.0 - smoothstep(0.0, 0.3, progress)) * 0.4;
	} else if (style == SHARD) {
		// 角度切成一格一格，每格一片，有的飛得遠。
		float slice = a / 6.28318 * 22.0 + phase * 5.0;
		vec4 h = fract(sin(vec4(floor(slice), floor(slice) + 3.1, 0.0, 0.0) * 12.9898) * 43758.5453);
		float edge = abs(fract(slice) - 0.5) * 2.0;
		float front = ease * (0.6 + 0.42 * h.x);
		float blade = front - edge * 0.16;
		power = line(r - blade, 0.05) * 1.1;
		power += step(r, blade) * smoothstep(front * 0.3, front, r) * step(0.5, h.y) * (1.0 - edge) * 0.75;
		power += step(r, front) * (1.0 - smoothstep(0.0, 0.35, progress)) * 0.35;
	} else {
		float front = ease * (0.72 + 0.34 * spike);
		power = line(r - front, mix(0.15, 0.03, t)) * 1.25;
		// 放射狀的光刺，跟在波後面。
		float ray = smoothstep(0.55, 0.80, fine);
		power += ray * step(r, front) * smoothstep(front * 0.3, front, r) * 0.95;
		// 慢半拍的第二圈，斷斷續續。
		power += line(r - late * 0.66, 0.03) * step(0.42, slow) * 0.75;
		power += step(r, front) * (1.0 - smoothstep(0.0, 0.4, progress)) * 0.35;
	}
	power *= fade * cone * strength;
	power = floor(power * 7.0 + fract(at.x * 0.5 + at.y * at.y * 0.75) * 0.9) / 7.0;
	// 只有最亮的那一線是白的，其餘留住自己的顏色，才看得出是哪一招。
	vec3 color = mix(deep, mid, clamp(power * 1.7, 0.0, 1.0));
	color = mix(color, hot, clamp(power * 1.4 - 0.95, 0.0, 0.85));
	COLOR = vec4(color * clamp(power, 0.0, 1.05), clamp(power * 0.8, 0.0, 0.75));
}
