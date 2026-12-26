shader_type canvas_item;
render_mode unshaded;
// 蓋在地上的印泥：有些地方沒蓋到，邊緣暈開，淡掉時從薄的地方先不見。顏色的透明度是還剩多少墨。

uniform sampler2D noise_tex : filter_linear, repeat_enable;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec4 mark = COLOR * vec4(1.0, 1.0, 1.0, texture(TEXTURE, UV).a);
	float wide = textureLod(noise_tex, at / 700.0, 0.0).r;
	float fine = textureLod(noise_tex, at / 210.0 + 0.37, 0.0).g;
	float thick = wide * 0.6 + fine * 0.4;
	float ink = smoothstep(0.30, 0.46, thick + (COLOR.a - 0.85) * 0.6 + 0.06);
	COLOR = vec4(mark.rgb * (0.8 + 0.45 * thick), mark.a * ink);
}
