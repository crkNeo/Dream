shader_type canvas_item;
// 從地上往上的一道柔光，裡面有幾條光絲慢慢飄。
render_mode unshaded, blend_add;

uniform sampler2D noise_tex : repeat_enable, filter_nearest;
uniform vec3 tint = vec3(1.0);
uniform float power = 1.0;
uniform float phase = 0.0;

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	// 上面比較寬，越高越淡。
	float side = abs(at.x) / mix(0.55, 1.0, at.y);
	float body = pow(max(1.0 - side, 0.0), 1.5);
	float rays = texture(noise_tex, vec2(at.x * 0.55 + phase + TIME * 0.012, at.y * 0.05 + TIME * 0.02)).r;
	rays = smoothstep(0.42, 0.72, rays);
	float fade = pow(1.0 - at.y, 1.35) * smoothstep(0.0, 0.05, at.y);
	float light = body * fade * (0.3 + 0.9 * rays) * (0.88 + 0.12 * sin(TIME * 2.2 + phase));
	COLOR = vec4(floor(tint * light * power * 16.0 + 0.5) / 16.0, 1.0);
}
