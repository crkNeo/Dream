shader_type canvas_item;
// 特別的東西腳下的光：貼地的一圈，裂紋裡透出光，慢慢轉、慢慢呼吸。
render_mode unshaded, blend_add;

uniform sampler2D noise_tex : repeat_enable, filter_nearest;
uniform vec3 tint = vec3(1.0);
uniform vec3 hot = vec3(1.0);
uniform float reach = 60.0;
uniform float power = 1.0;
uniform float cracks = 1.0; // 1 是裂紋，0 是乾淨的光圈
uniform float phase = 0.0;

varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	// 換回地面座標，圓才會貼在地上。
	vec2 pixel = floor(spot);
	vec2 at = vec2(pixel.y + pixel.x * 0.5, pixel.y - pixel.x * 0.5) / reach;
	float far = length(at);
	if (far > 1.0) {
		discard;
	}
	float turn = atan(at.y, at.x) / 6.2832;
	float beat = 0.82 + 0.18 * sin(TIME * 2.2 + phase);
	float rough = texture(noise_tex, at * 0.42 + phase).r;
	float fine = texture(noise_tex, at * 1.1 - phase).r;
	// 裂紋：雜訊剛好在中間值的細線，越靠中間越密。
	float vein = 1.0 - smoothstep(0.0, 0.045 + 0.05 * (1.0 - far), abs(rough + (fine - 0.5) * 0.25 - 0.5));
	float flow = 0.45 + 0.55 * sin(far * 11.0 - TIME * 2.6 + rough * 6.0);
	float light = vein * cracks * (1.0 - far) * (0.7 + 0.9 * max(flow, 0.0));
	// 兩圈細環，外圈有刻度，往相反方向轉。
	float outer = 1.0 - smoothstep(0.0, 0.022, abs(far - 0.9));
	outer *= step(0.28, fract(turn * 24.0 + TIME * 0.05));
	float inner = 1.0 - smoothstep(0.0, 0.018, abs(far - 0.7 - 0.012 * sin(TIME * 1.7)));
	inner *= step(0.5, fract(turn * 6.0 - TIME * 0.04));
	float ticks = step(0.86, fract(turn * 12.0 - TIME * 0.05)) * step(0.76, far) * step(far, 0.86);
	light += (outer * 0.75 + inner * 0.45 + ticks * 0.6) * (0.4 + 0.6 * beat);
	float pool = pow(max(1.0 - far, 0.0), 1.7) * 0.5 * beat;
	vec3 color = tint * (light + pool) + hot * pow(max(light, 0.0), 2.0) * 0.5;
	COLOR = vec4(floor(color * power * 14.0 + 0.5) / 14.0, 1.0);
}
