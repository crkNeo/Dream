shader_type canvas_item;
// 傳送門：立在地上的一道裂口，裡面是旋轉的夢。open 從 0 到 1 慢慢撕開。

uniform float open : hint_range(0.0, 1.0) = 0.0;
uniform vec3 deep = vec3(0.10, 0.06, 0.28);
uniform vec3 glow = vec3(0.35, 0.95, 0.88);
uniform vec3 core = vec3(0.93, 1.0, 0.97);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// 先對齊像素格，才會和場景同一種顆粒。
	vec2 size = vec2(64.0, 96.0);
	vec2 at = (floor(UV * size) + 0.5) / size * 2.0 - 1.0;
	at.x /= max(open, 0.02) * 0.80;
	at.y /= 0.35 + 0.60 * open;
	float edge = noise(at * 3.0 + vec2(0.0, -TIME * 1.4)) * 0.16;
	float far = length(at) + edge;
	float turn = atan(at.y, at.x);
	// 用圓周座標取雜訊，轉一圈才接得起來。
	float spin = turn + far * 3.4 - TIME * 1.5;
	float swirl = noise(vec2(cos(spin), sin(spin)) * 2.2 + vec2(far * 3.0 - TIME * 0.6, 7.0));
	swirl = floor(swirl * 5.0) / 5.0;
	vec3 color = mix(core, mix(glow, deep, swirl), smoothstep(0.05, 0.62, far));
	color = mix(color, glow * 1.25, smoothstep(0.74, 0.90, far));
	color = mix(color, core, smoothstep(0.90, 0.96, far));
	float inside = step(far, 1.0);
	float halo = max(0.0, 1.0 - (far - 1.0) / 0.35) * (1.0 - inside) * 0.35;
	COLOR = vec4(mix(glow, color, inside), max(inside, halo) * step(0.01, open));
}
