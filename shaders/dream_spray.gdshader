shader_type canvas_item;
// 一把噴出去的碎片：紙屑、玻璃、墨滴、花瓣、火星、煙。
// 每一片飛到哪裡都用公式直接算，不用每個畫面在腳本裡推，所以可以放很多。
// 同一份碎片畫兩次：還在飛的一次，掉到地上的一次（要壓在紅色預告下面）。
render_mode unshaded, blend_premul_alpha;

const int SPARK = 0;
const int PAPER = 1;
const int GLASS = 2;
const int DROP = 3;
const int PETAL = 4;
const int SMOKE = 5;
const int STAR = 6;
const int CHUNK = 7;

uniform int kind = 0;
uniform float age = 0.0;
uniform float amount = 32.0;
uniform float seed = 0.0;
// 朝哪裡噴、散多開。cone 是 PI 就是四面八方。
uniform float aim = 0.0;
uniform float cone = 3.14159;
uniform float spread = 4.0;
uniform vec2 speed = vec2(40.0, 200.0);
uniform vec2 lift = vec2(8.0, 24.0);
uniform vec2 rise = vec2(20.0, 100.0);
uniform vec2 life = vec2(0.4, 0.9);
uniform vec2 size = vec2(2.0, 4.0);
uniform float fall = 240.0;
uniform float drag = 3.0;
uniform float bounce = 0.0;
uniform float sway = 0.0;
// 前幾秒內陸續噴出來，0 是同時。
uniform float stagger = 0.0;
// 1 是發光（疊加上去），0 是實心的東西。
uniform float glow = 1.0;
uniform vec3 pale : source_color = vec3(1.0);
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 deep : source_color = vec3(1.0);

varying vec2 corner;
varying flat vec3 paint;
varying flat vec4 state; // 壽命走了幾成、翻面、編號、落地了沒

vec4 dice(float n) {
	return fract(sin(vec4(n, n + 17.3, n + 41.7, n + 73.1)) * vec4(43758.55, 22578.15, 19642.35, 34761.43));
}

void vertex() {
	float id = UV.x;
	bool is_floor = UV.y > 0.5;
	corner = VERTEX;
	vec4 a = dice(id * 1.37 + seed);
	vec4 b = dice(id * 2.91 + seed + 9.0);
	float t = age - a.w * stagger;
	float full = mix(life.x, life.y, a.x);
	float part = t / full;
	// 兩個亂數相加，中間多、兩邊少。
	float way = aim + (a.y + b.z - 1.0) * cone;
	float fast = mix(speed.x, speed.y, a.z * a.z * 0.6 + b.w * 0.4);
	float up = mix(lift.x, lift.y, b.x);
	float jump = mix(rise.x, rise.y, b.y);
	float land = 99.0;
	if (fall > 0.0) {
		land = (jump + sqrt(jump * jump + 2.0 * fall * up)) / fall;
	}
	float hop = (fall * land - jump) * bounce;
	float rest = land + (fall > 0.0 ? 2.0 * hop / fall : 0.0);
	bool is_down = t >= rest;
	float flying = min(t, rest);
	float gone = fast * (1.0 - exp(-drag * flying)) / drag;
	vec2 ground = vec2(cos(way), sin(way)) * (gone + spread * sqrt(b.w));
	float height = up + jump * flying - 0.5 * fall * flying * flying;
	if (t > land) {
		float again = flying - land;
		height = hop * again - 0.5 * fall * again * again;
	}
	height = max(height, 0.0);
	vec2 at = vec2(ground.x - ground.y, (ground.x + ground.y) * 0.5 - height);
	at.x += sin(flying * (4.0 + 4.0 * a.x) + a.y * 6.28) * sway * min(flying * 2.0, 1.0);

	float wide = mix(size.x, size.y, a.z);
	vec2 shape = corner * wide;
	float flip = cos(flying * (9.0 + 9.0 * b.x) + b.y * 6.28);
	float turn = flying * (6.0 + 10.0 * a.x) * (a.y > 0.5 ? 1.0 : -1.0) + a.z * 6.28;
	if (kind == SPARK) {
		// 火星朝飛的方向拉長。
		vec2 v = vec2(cos(way) - sin(way), (cos(way) + sin(way)) * 0.5) * fast * exp(-drag * flying);
		v.y -= is_down ? 0.0 : (jump - fall * flying);
		float quick = length(v);
		float cut = max(1.0 - part, 0.0);
		vec2 line = quick > 1.0 ? v / quick : vec2(1.0, 0.0);
		vec2 long_way = line * corner.x * max(quick * 0.055, wide);
		shape = long_way * (0.35 + 0.65 * cut) + vec2(-line.y, line.x) * corner.y * max(wide * cut, 1.0);
	} else if (kind == SMOKE) {
		shape = corner * wide * (0.5 + 1.1 * sqrt(clamp(part, 0.0, 1.0))) * vec2(1.0, 0.8);
	} else if (is_down) {
		// 攤在地上，壓扁成地面的角度。
		float lie = a.z * 6.28;
		shape = vec2(corner.x * cos(lie) - corner.y * sin(lie), corner.x * sin(lie) + corner.y * cos(lie));
		shape *= wide * (kind == DROP ? 1.7 : 1.05);
		shape.y *= 0.5;
	} else if (kind == PAPER || kind == PETAL) {
		shape.x *= max(abs(flip), 0.2);
		shape = vec2(shape.x * cos(turn) - shape.y * sin(turn), shape.x * sin(turn) + shape.y * cos(turn));
	} else if (kind == GLASS || kind == CHUNK) {
		shape = vec2(shape.x * cos(turn) - shape.y * sin(turn), shape.x * sin(turn) + shape.y * cos(turn));
	} else if (kind == DROP) {
		shape.y *= 1.25;
	}
	bool is_hidden = id >= amount || t < 0.0 || part >= 1.0 || is_down != is_floor;
	VERTEX = is_hidden ? vec2(0.0) : floor(at + 0.5) + shape;
	float pick = b.z;
	paint = pick < 0.34 ? pale : (pick < 0.7 ? tint : deep);
	state = vec4(part, flip, a.x, is_down ? 1.0 : 0.0);
}

void fragment() {
	float part = state.x;
	vec3 color = paint;
	float solid = 1.0;
	float shine = glow;
	vec2 p = corner * 2.0;
	if (kind == SPARK) {
		// 剛噴出來最亮，快滅時剩下暗色。
		color = mix(mix(pale, paint, smoothstep(0.0, 0.3, part)), deep, smoothstep(0.55, 1.0, part));
		solid = 1.0 - smoothstep(0.7, 1.0, part) * 0.7;
	} else if (kind == PAPER) {
		solid = step(abs(p.y), 0.72);
		color *= state.y > 0.0 ? 1.0 : 0.66;
		// 紙上的字，兩條。
		color *= abs(abs(p.y) - 0.3) < 0.12 && abs(p.x) < 0.55 ? 0.72 : 1.0;
	} else if (kind == GLASS) {
		solid = step(abs(p.x) * 1.2 + p.y * 0.5, 0.55);
		float glint = smoothstep(0.75, 1.0, abs(state.y));
		color = color * (0.5 + 0.35 * (1.0 - p.x)) + vec3(glint);
		shine = max(shine, glint);
		solid *= 0.9;
	} else if (kind == DROP) {
		float r = length(p);
		solid = step(r, 0.95);
		color += step(length(p + vec2(0.35, 0.4)), 0.3) * 0.45 * (1.0 - state.w);
	} else if (kind == PETAL) {
		solid = step(length(p * vec2(1.0, 1.5) - vec2(0.0, 0.25 * p.x * p.x)), 0.95);
		color *= state.y > 0.0 ? 1.0 - 0.2 * p.x : 0.72;
	} else if (kind == SMOKE) {
		float r = length(p);
		float puff = 1.0 - smoothstep(0.35, 1.0, r + 0.25 * sin(p.x * 4.0 + state.z * 20.0) * sin(p.y * 5.0));
		solid = puff * (1.0 - part) * 0.5;
		color *= 0.75 + 0.35 * (0.5 - p.y * 0.5);
		solid = floor(solid * 5.0 + 0.5) / 5.0;
	} else if (kind == STAR) {
		// 四個尖的亮點，一閃一閃。
		float arm = abs(p.x) * abs(p.y);
		float blink = 0.55 + 0.45 * sin(age * 22.0 + state.z * 40.0);
		solid = step(arm, 0.045) * step(max(abs(p.x), abs(p.y)), blink);
		color = mix(color, vec3(1.0), step(length(p), 0.3));
	} else {
		solid = step(max(abs(p.x), abs(p.y) * 1.25), 0.92);
		color *= p.x + p.y > 0.0 ? 0.62 : 1.0;
	}
	float fade = 1.0 - smoothstep(0.72, 1.0, part);
	solid *= fade;
	if (solid < 0.02) {
		discard;
	}
	COLOR = vec4(color * solid, solid * (1.0 - shine));
}
