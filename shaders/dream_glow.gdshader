shader_type canvas_item;
// 燈泡周圍的光暈。
render_mode unshaded, blend_add;

void fragment() {
	float far = length(UV - 0.5) * 2.0;
	float power = pow(max(1.0 - far, 0.0), 2.4);
	COLOR = vec4(COLOR.rgb * floor(power * 12.0 + 0.5) / 12.0 * COLOR.a, 1.0);
}
