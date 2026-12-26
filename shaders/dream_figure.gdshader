shader_type canvas_item;
// 角色：每個像素都有朝向，所以光從哪邊來，哪邊就亮。
render_mode unshaded;

#include "res://shaders/dream_light.gdshaderinc"

uniform sampler2D normal_tex : filter_nearest, repeat_disable;
uniform float white = 0.0; // 受擊閃白
uniform float dread = 0.0; // 恐慌：黑影從腳往上爬
uniform float vanish = 0.0; // 王藏起來：只留下腳邊
uniform float blush = 0.0; // 著迷：從臉往下泛紅
uniform float dissolve = 0.0; // 0 完整，1 完全散掉
uniform vec3 edge_light = vec3(0.03, 0.042, 0.1); // 輪廓邊光
uniform vec3 outline_light = vec3(0.0); // 最外圈的描邊發光
uniform vec3 shine = vec3(0.0); // 被打中時整圈輪廓亮起來
uniform vec3 gem = vec3(0.0); // 凍住的夢：灰階的部分換成這個顏色的晶體，自己會發光
uniform vec4 ghost = vec4(0.0); // 殘影顏色，a 是濃度

varying flat vec2 origin;
varying vec2 local;

void vertex() {
	origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	local = VERTEX;
}

void fragment() {
	vec4 base = COLOR;
	if (base.a < 0.01) {
		discard;
	}
	vec3 data = texture(normal_tex, UV).rgb;
	vec2 pixel = floor(local);
	float z = max(-local.y, 0.0);
	vec3 p = vec3(origin.y + origin.x * 0.5, origin.y - origin.x * 0.5, z);
	vec3 color = to_linear(base.rgb);
	float alpha = base.a;
	if (data.r + data.g + data.b > 0.01) {
		vec3 normal = normalize(data * 2.0 - 1.0);
		Lit lit = light_at(p, normal, 0.42, 16.0, 1.0, 0.72, origin + pixel);
		// 光的色相只吃一部分，衣服的顏色才認得出來。
		float gray = dot(lit.diffuse, vec3(0.3, 0.5, 0.2));
		vec3 even = mix(lit.diffuse, vec3(gray) * vec3(1.06, 1.0, 1.02), 0.4);
		// 主角與怪物永遠比背景亮一點，暗處也看得見。
		even = even * 1.35 + vec3(0.05, 0.055, 0.105);
		float rim = smoothstep(0.5, 0.95, 1.0 - dot(normal, EYE));
		even += rim * lit.diffuse * 0.3;
		// 提燈就在身邊，只限制光的強度，不壓角色自己的顏色，臉才會比衣服亮。
		even *= 1.55 / (1.0 + 1.15 * max(even.r, max(even.g, even.b)));
		color = color * even + min(lit.shine, vec3(0.5)) * 0.08;
		if (dread > 0.0) {
			float climb = z / 46.0 + (noise_at(pixel + vec2(0.0, TIME * 16.0), 5.0, 0) - 0.5) * 0.7;
			float cover = 1.0 - smoothstep(dread - 0.10, dread + 0.02, climb);
			float line = smoothstep(dread - 0.14, dread, climb) * (1.0 - smoothstep(dread, dread + 0.08, climb));
			color = mix(color, vec3(0.006, 0.003, 0.014), cover * 0.86) + vec3(0.20, 0.07, 0.42) * line;
		}
		if (blush > 0.0) {
			float pulse = 0.85 + 0.15 * sin(TIME * 7.0);
			float down = smoothstep(1.0 - blush * 1.25, 1.15 - blush * 0.9, z / 46.0 + (noise_at(pixel, 6.0, 1) - 0.5) * 0.25);
			float shade = dot(color, vec3(0.35, 0.45, 0.2));
			vec3 rose = shade * vec3(2.6, 0.75, 1.45) + vec3(0.085, 0.008, 0.036);
			color = mix(color, rose, down * 0.72 * pulse);
		}
		// 固定亮度的邊光，站在暗處也分得出輪廓。
		color += smoothstep(0.35, 0.85, rim) * (edge_light + shine * 0.9) + outline_light * 0.07 + shine * 0.05;
	} else {
		color *= 2.4;
		color += (outline_light + shine) * (1.0 - smoothstep(0.02, 0.12, max(color.r, max(color.g, color.b))));
	}
	color = to_screen(color);
	if (gem.r + gem.g + gem.b > 0.0 && max(base.r, max(base.g, base.b)) - min(base.r, min(base.g, base.b)) < 0.06) {
		// 暗部是很濃的本色，中間是本色，亮部燒到白。裡面有光慢慢流過。
		float flow = noise_at(pixel + vec2(TIME * 5.0, z * 0.6 - TIME * 11.0), 14.0, 0);
		float shade = clamp(base.g + (flow - 0.5) * 0.3, 0.0, 1.0);
		vec3 deep = gem * gem * 0.22 + vec3(0.02, 0.01, 0.06);
		// 只有稜線和尖端燒到白，面都留著顏色，不然整塊會糊成一片。
		color = mix(deep, gem * 0.82, smoothstep(0.05, 0.86, shade));
		color = mix(color, vec3(1.0), smoothstep(0.86, 1.0, base.g) * 0.85);
		// 偶爾一道亮光從左上掃到右下。
		float sweep = fract((pixel.x + pixel.y * 0.6) / 190.0 - TIME * 0.22);
		color += (gem * 0.4 + 0.25) * smoothstep(0.93, 0.965, sweep) * (1.0 - smoothstep(0.965, 1.0, sweep));
	}
	color = mix(color, base.rgb * 0.6 + vec3(0.62, 0.5, 0.36), white);
	if (dissolve > 0.0) {
		float n = noise_at(pixel + origin * 0.31, 3.3, 0) * 0.62 + noise_at(pixel + 40.0, 8.0, 1) * 0.38;
		float cut = dissolve * 1.25 - clamp(z / 60.0, 0.0, 1.0) * 0.2;
		if (n < cut) {
			alpha = 0.0;
		} else if (n < cut + 0.13) {
			color = mix(vec3(1.0, 0.72, 0.4), vec3(0.75, 0.35, 1.0), clamp((n - cut) / 0.13, 0.0, 1.0)) * 1.2;
		}
	}
	if (vanish > 0.0) {
		float body = smoothstep(17.0, 34.0, z + (noise_at(pixel + vec2(TIME * 9.0, TIME * 14.0), 7.0, 0) - 0.5) * 16.0);
		alpha *= 1.0 - vanish * body;
		color = mix(color, color * vec3(0.55, 0.45, 0.9), vanish * body);
	}
	if (ghost.a > 0.0) {
		color = ghost.rgb * (0.55 + 0.45 * base.r);
		alpha *= ghost.a * step(grain_at(FRAGCOORD.xy), 0.85);
	}
	COLOR = vec4(color, alpha);
}
