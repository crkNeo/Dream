shader_type canvas_item;
// 開頭大圖用：在幾個點附近輕輕推一下，讓畫好的人會呼吸、手會鬆、袖子會垂。
// 每個點是橢圓，越靠近推越多；pinch 是往中心縮，讓走廊盡頭的門退遠。

uniform vec2 full = vec2(1344.0, 756.0);
uniform vec4 spots[6];
uniform vec2 pushes[6];
uniform float pinches[6];

varying vec4 tint;

void vertex() {
	// 整層調亮調暗要自己乘回去，不然會被貼圖蓋掉。
	tint = COLOR;
}

void fragment() {
	vec2 at = UV * full;
	vec2 from = at;
	for (int i = 0; i < 6; i++) {
		vec2 away = (at - spots[i].xy) / max(spots[i].zw, vec2(1.0));
		float near = exp(-dot(away, away));
		from -= pushes[i] * near;
		from += (at - spots[i].xy) * pinches[i] * near;
	}
	COLOR = texture(TEXTURE, clamp(from / full, vec2(0.0), vec2(1.0))) * tint;
}
