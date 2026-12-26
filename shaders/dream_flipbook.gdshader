shader_type canvas_item;
render_mode blend_add, unshaded;
// 連續圖只有亮度，這裡染色：暗的是招式的顏色，最亮的地方燒成白的。

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float light = texture(TEXTURE, UV).r;
	vec3 body = tint.rgb * light;
	COLOR = vec4(mix(body, vec3(1.0, 0.98, 0.94), smoothstep(0.72, 1.0, light) * 0.85) * tint.a, 1.0);
}
