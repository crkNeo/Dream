shader_type canvas_item;
// 鬧鐘三連震：貼著地面往外擴散的鐘面。
render_mode unshaded, blend_add;

uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float progress = 0.0;
uniform float reach = 96.0;
uniform float phase = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 at = floor(local) + 0.5;
	vec2 g = vec2(at.y + at.x * 0.5, at.y - at.x * 0.5);
	float r = length(g) / reach;
	float a = atan(g.y, g.x) + phase;
	float front = 1.0 - pow(1.0 - progress, 2.6);
	float fade = pow(1.0 - progress, 1.3);
	float n = textureLod(noise_tex, vec2(a * 0.25, r * 0.06 - progress * 0.05), 0.0).g;
	float gap = front - r;
	float power = (1.0 - smoothstep(0.0, 0.05, abs(gap))) * 1.2;
	power += step(0.0, gap) * (1.0 - smoothstep(0.0, 0.42, gap)) * (0.2 + n * 0.5);
	// 十二個刻度，整點比較長。
	float tick = abs(fract(a / 6.28318 * 12.0 + 0.5) - 0.5) * 6.28318 / 12.0 * r * reach;
	float big = step(abs(fract(a / 6.28318 * 4.0 + 0.5) - 0.5), 0.09);
	if (tick < 1.6 + big && r < front * 0.93 && r > front * (0.8 - big * 0.12)) {
		power += 1.0;
	}
	power *= fade * step(r, 1.02);
	power = floor(power * 6.0 + fract(at.x * 0.5 + at.y * at.y * 0.75) * 0.9) / 6.0;
	vec3 color = mix(vec3(0.45, 0.2, 0.75), vec3(1.0, 0.72, 0.3), clamp(power * 1.4, 0.0, 1.0));
	color = mix(color, vec3(1.0, 0.95, 0.8), clamp(power - 0.7, 0.0, 1.0));
	COLOR = vec4(color * clamp(power, 0.0, 1.3), 1.0);
}
