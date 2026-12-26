shader_type canvas_item;
// 揮打的光弧。畫在地面平面上，和攻擊範圍完全一致。
// 主角的是一片實心的月牙：硬邊、分四層顏色、外面一圈暗邊，站在路燈下也看得出形狀。
// 收的時候尾巴追上刀頭、整片變細、斷成幾截，不用變淡。怪的是幾道爪痕，另外一種畫法。
render_mode unshaded, blend_premul_alpha;

uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float progress = 0.0;
uniform float aim = 0.0;
uniform float reach = 56.0;
uniform float half_angle = 1.0;
uniform float turn = 1.0;
uniform float heavy = 0.0;
uniform float phase = 0.0;
// 1 時只畫亮芯，蓋在敵人前面用。
uniform float is_core = 0.0;
// 大於 0 時是幾道爪痕，敵人用。
uniform float claws = 0.0;
uniform vec3 deep = vec3(0.42, 0.15, 0.62);
uniform vec3 mid = vec3(1.0, 0.60, 0.16);
uniform vec3 hot = vec3(1.0, 0.94, 0.72);

varying vec2 local;

void vertex() {
	local = VERTEX;
}

float line(float gap, float wide) {
	return 1.0 - smoothstep(0.0, wide, abs(gap));
}

// 月牙在這一點的顏色。a 是揮到哪裡（-1 到 1），r 是離身體多遠（1 是攻擊範圍的邊）。
vec4 crescent(float a, float r) {
	// 刀頭先衝到底，尾巴晚一點才追上來。
	float head = mix(-1.0, 1.06, 1.0 - pow(1.0 - min(progress * 2.2, 1.0), 2.0));
	float chase = clamp((progress - 0.30) / 0.66, 0.0, 1.0);
	float tail = mix(-1.02, 1.0, chase * chase * (3.0 - 2.0 * chase));
	float u = (head - a) / max(head - tail, 0.02);
	float pixel = 1.0 / reach;
	float rim = 1.2 * pixel;
	float along = rim / half_angle;
	float shrink = 1.0 - smoothstep(0.45, 1.0, progress) * 0.75;
	float wide = (0.34 + 0.14 * heavy) * shrink;
	// 兩頭尖、靠近刀頭的地方最厚。
	float full = u < 0.24 ? sqrt(max(u, 0.0) / 0.24) : pow(max(1.0 - (u - 0.24) / 0.76, 0.0), 0.85);
	float thick = wide * full;
	float depth = 0.985 - r;
	bool is_near = a < head + along && a > tail - along;
	// 尾巴不是整齊的一片：一條一條的，有的先斷，像筆刷拖過去。
	float lane = fract(sin(floor(depth * reach / 1.5) * 12.9898 + phase * 78.0) * 43758.5453);
	bool is_in = u > 0.0 && u < 1.0 - lane * lane * 0.55 && depth > 0.0 && depth < thick;
	bool is_rim = is_near && u < 0.55 && depth > -rim && depth < thick + rim && thick > 0.0;
	// 快收完時斷成幾截，缺口越來越大。
	float slot = fract(a * half_angle * 3.2 + phase * 9.0 + depth * 1.5);
	float gap = smoothstep(0.55, 0.95, progress) * 0.8;
	if (slot < gap) {
		is_in = false;
		is_rim = false;
	}
	// 冷下來：亮的那一層越來越窄，最後只剩暗色。
	float heat = (1.0 - smoothstep(0.35, 0.8, progress)) * (1.0 - u * 0.75);
	float layer = depth / max(thick, 0.001);
	if (is_in) {
		if (layer < 0.52 * heat) {
			return vec4(hot, 1.0);
		}
		// 蓋在敵人前面的那一層只留最亮的地方，敵人還是看得到。
		if (is_core > 0.5) {
			return vec4(0.0);
		}
		if (layer < 0.30 + 0.45 * heat) {
			return vec4(mid, 1.0);
		}
		return layer < 0.72 + 0.16 * heat ? vec4(mid * vec3(0.90, 0.76, 0.55), 1.0) : vec4(deep * 0.55, 1.0) * 0.9;
	}
	if (is_core > 0.5) {
		return vec4(0.0);
	}
	if (is_rim) {
		return vec4(deep * 0.35, 1.0) * 0.85;
	}
	// 跟在後面的兩道細線，慢半拍，各自兩頭尖。
	for (int i = 0; i < 2; i++) {
		float where = 0.56 - float(i) * 0.15;
		float late = (u - 0.10 - float(i) * 0.10) / 0.55;
		float slim = (1.7 + heavy) * pixel * sin(clamp(late, 0.0, 1.0) * 3.14159) * shrink;
		if (abs(r - where) < slim && slot >= gap) {
			return vec4(i == 0 ? mid : mid * vec3(0.90, 0.76, 0.55), 1.0);
		}
	}
	return vec4(0.0);
}

// 怪的爪痕：一絲一絲的，和主角的月牙分得出來。
vec4 scratch(float a, float r, vec2 at) {
	float head = mix(-1.0, 1.05, 1.0 - pow(1.0 - min(progress * 2.1, 1.0), 2.0));
	float behind = (head - a) / 1.8;
	float power = 0.0;
	if (is_core < 0.5 && behind > 0.0 && a > -1.0 && r < 1.06) {
		float body = 1.0 - clamp(behind, 0.0, 1.0);
		float melt = smoothstep(0.38, 1.0, progress + (1.0 - body) * 0.22);
		float silk = textureLod(noise_tex, vec2(a * 0.05 * half_angle + phase, r * 0.34 + phase), 0.0).r;
		float grit = textureLod(noise_tex, vec2(a * 0.22 * half_angle + phase, r * 0.12), 0.0).g;
		float keep = step(melt, 0.25 + silk * 0.8) * (1.0 - melt * 0.6);
		for (float i = 0.0; i < claws; i += 1.0) {
			float where = 0.94 - i * 0.17;
			float thick = 0.055 * body * (1.0 - a * a * 0.6);
			power += line(r - where - a * 0.05, max(thick, 0.004)) * keep * 1.25;
		}
		power *= 0.75 + grit * 0.45;
	}
	power = floor(power * 7.0 + fract(at.x * 0.5 + at.y * at.y * 0.75) * 0.9) / 7.0;
	vec3 color = mix(deep, mid, clamp(power * 1.9, 0.0, 1.0));
	color = mix(color, hot, clamp(power * 1.5 - 0.95, 0.0, 0.9));
	return vec4(color * clamp(power, 0.0, 1.0), clamp(power * 0.85, 0.0, 0.8));
}

void fragment() {
	vec2 at = floor(local) + 0.5;
	vec2 g = vec2(at.y + at.x * 0.5, at.y - at.x * 0.5);
	float r = length(g) / reach;
	float a = atan(g.y, g.x) - aim;
	a = (a - 6.28318 * floor((a + 3.14159) / 6.28318)) * turn / half_angle;
	COLOR = claws > 0.5 ? scratch(a, r, at) : crescent(a, r);
}
