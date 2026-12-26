shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// 罩在敵人身上的護盾：像肥皂泡，邊緣亮、中間透，油光慢慢流；快破的時候浮出裂紋。
// COLOR.r 是剩多少，g 是撐開了多少，b 是每顆不同的起點。

uniform sampler2D noise_tex : filter_linear, repeat_enable;

varying vec3 info;

void vertex() {
	info = COLOR.rgb;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float r = length(at);
	float seed = info.b * 9.0;
	float flow = textureLod(noise_tex, at * 0.035 + vec2(TIME * 0.03, -TIME * 0.045) + seed, 0.0).r;
	float rim = smoothstep(0.55, 0.97, r);
	// 油光：顏色跟著厚薄在藍、紫、粉之間走。
	vec3 film = 0.62 + 0.38 * cos(6.2832 * (flow * 1.6 + r * 0.5) + vec3(3.6, 4.4, 2.2));
	vec3 tint = mix(vec3(0.52, 0.50, 1.0), film, 0.55);
	float glow = rim * rim * (0.30 + 0.32 * info.r) + 0.07;
	// 左上一道彎彎的高光，右下一小點反光。
	float turn = atan(at.y, at.x);
	float shine = smoothstep(0.75, 0.0, abs(turn + 2.25)) * smoothstep(0.09, 0.0, abs(r - 0.78));
	shine += 0.5 * smoothstep(0.35, 0.0, abs(turn - 0.85)) * smoothstep(0.06, 0.0, abs(r - 0.82));
	// 剩不到一半才裂。
	float split = textureLod(noise_tex, at * 0.05 + seed, 0.0).g;
	float crack = smoothstep(0.022, 0.0, abs(split - 0.5)) * smoothstep(0.55, 0.1, info.r);
	vec3 light = tint * glow + vec3(0.95, 0.96, 1.0) * (shine * 0.75 + crack * 0.6);
	float solid = rim * 0.22 + 0.05 + shine * 0.4 + crack * 0.4;
	float inside = step(r, 1.0) * info.g;
	COLOR = vec4(light, solid) * inside;
}
