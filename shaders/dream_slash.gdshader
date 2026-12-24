shader_type canvas_item;
// 提燈揮打的光弧。畫在地面平面上，和攻擊範圍完全一致。
render_mode unshaded, blend_add;

uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float progress = 0.0;
uniform float aim = 0.0;
uniform float reach = 56.0;
uniform float half_angle = 1.0;
uniform float turn = 1.0;
uniform float heavy = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 at = floor(local) + 0.5;
	vec2 g = vec2(at.y + at.x * 0.5, at.y - at.x * 0.5);
	float r = length(g) / reach;
	float a = atan(g.y, g.x) - aim;
	a = (a - 6.28318 * floor((a + 3.14159) / 6.28318)) * turn / half_angle;
	float head = mix(-1.0, 1.05, 1.0 - pow(1.0 - min(progress * 1.9, 1.0), 2.0));
	float fade = 1.0 - smoothstep(0.45, 1.0, progress);
	float behind = (head - a) / 1.7;
	float power = 0.0;
	if (behind > 0.0 && a > -1.0 && a < 1.05) {
		float body = 1.0 - clamp(behind, 0.0, 1.0);
		float inner = mix(0.86, 0.42, body * (0.75 + heavy * 0.25));
		float n = textureLod(noise_tex, vec2(a * 0.09 * half_angle + progress * 0.06, r * 0.05), 0.0).r;
		float edge = smoothstep(inner - 0.02, inner + 0.12, r) * (1.0 - smoothstep(0.93, 1.02, r));
		power = edge * body * fade * (0.55 + n * 0.85);
		power += (1.0 - smoothstep(0.0, 0.05, abs(r - 0.95))) * body * fade * 0.9;
		power += (1.0 - smoothstep(0.0, 0.09, behind)) * edge * fade * 1.1;
	}
	power = floor(power * 6.0 + fract(at.x * 0.5 + at.y * at.y * 0.75) * 0.9) / 6.0;
	vec3 color = mix(vec3(0.62, 0.16, 0.3), vec3(1.0, 0.5, 0.16), clamp(power * 1.7, 0.0, 1.0));
	color = mix(color, vec3(1.0, 0.9, 0.62), clamp(power * 1.5 - 0.7, 0.0, 1.0));
	COLOR = vec4(color * clamp(power, 0.0, 1.0) * 0.88, 1.0);
}
