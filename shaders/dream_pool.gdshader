shader_type canvas_item;
// 地上的黑影：邊緣一直蠕動，往外伸出像手的影子，裡面有暗紫色的漩渦。
render_mode unshaded;

uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float reach = 64.0;
uniform float open = 1.0;
uniform float fade = 1.0;
// 每疊一層恐慌就往外盪一圈，1 剛盪出去，0 結束。
uniform float beat = 0.0;
// 自己的時鐘，命中停頓時才會一起停。
uniform float clock = 0.0;

varying vec2 local;

float grain(vec2 p, float size, int channel) {
	vec2 q = p / size;
	vec2 cell = floor(q);
	vec2 f = q - cell;
	f = f * f * (3.0 - 2.0 * f);
	vec4 n = textureLod(noise_tex, (cell + f + 0.5) / 256.0, 0.0);
	return channel == 0 ? n.r : (channel == 1 ? n.g : n.b);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 at = floor(local) + 0.5;
	vec2 g = vec2(at.y + at.x * 0.5, at.y - at.x * 0.5);
	float r = length(g) / reach;
	float a = atan(g.y, g.x);
	float grow = 1.0 - pow(1.0 - open, 3.0);
	float shrink = smoothstep(0.0, 1.0, fade);
	// 手：幾條往外伸的影子，長短一直變。
	float turn = a * 2.387;
	float finger = pow(abs(sin(turn + sin(clock * 0.9 + a * 2.0) * 0.35)), 5.0);
	float length_now = 0.10 + 0.22 * grain(vec2(floor(turn / 3.14159 + 0.5) * 17.0, clock * 9.0), 9.0, 1);
	float wobble = (grain(g + vec2(clock * 14.0, -clock * 9.0), 13.0, 0) - 0.5) * 0.24;
	float edge = (0.80 + wobble + finger * length_now) * grow * mix(0.35, 1.0, shrink);
	if (r > edge) {
		discard;
	}
	float inside = (edge - r) / max(edge, 0.01);
	// 漩渦：越靠中心轉得越快。
	float swirl = a + (1.0 - r) * 3.2 + clock * 0.8;
	float wave = grain(vec2(cos(swirl), sin(swirl)) * r * 60.0 + clock * 6.0, 9.0, 2);
	vec3 color = mix(vec3(0.015, 0.006, 0.035), vec3(0.10, 0.045, 0.20), smoothstep(0.45, 0.8, wave));
	color = mix(color, vec3(0.26, 0.11, 0.48), smoothstep(0.72, 0.86, wave) * 0.8);
	float rim = 1.0 - smoothstep(0.0, 0.07, inside);
	color = mix(color, vec3(0.60, 0.30, 0.98), rim * (0.45 + 0.35 * sin(clock * 5.0 + a * 3.0)));
	// 紫色閃電，從中心往外裂。
	float crack = abs(grain(g * 1.4 + vec2(clock * 5.0, 0.0), 17.0, 0) - 0.5);
	float lit = 0.35 + 0.65 * step(0.45, fract(clock * 1.3 + grain(g, 40.0, 1) * 2.0));
	color = mix(color, vec3(0.80, 0.52, 1.0), (1.0 - smoothstep(0.0, 0.022, crack)) * lit * smoothstep(0.05, 0.25, inside));
	float wave_at = (1.0 - beat) * edge;
	color += vec3(0.62, 0.32, 1.0) * (1.0 - smoothstep(0.0, 0.09, abs(r - wave_at))) * beat;
	float alpha = mix(0.90, 0.97, smoothstep(0.0, 0.3, inside)) * smoothstep(0.0, 0.35, fade);
	COLOR = vec4(color, alpha);
}
