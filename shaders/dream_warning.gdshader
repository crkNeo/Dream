shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// 地上的攻擊預告：燒紅的地面，亮邊從出手的人往外推，推到底就是生效的時候。
// 頂點資料：UV 是 1 加上（離源頭多遠、離中線多遠），都是 0 到 1；UV 是 0 的是外框線，照原色畫。
// COLOR.r 是填到哪裡，g 是 1 時為打不到主角的，b 是 1 時整片一起變深。

uniform sampler2D noise_tex : filter_linear, repeat_enable;

varying vec4 info;
varying vec2 at;

void vertex() {
	info = COLOR;
	at = VERTEX;
}

void fragment() {
	if (UV.x < 0.5) {
		COLOR = vec4(info.rgb * info.a, info.a);
	} else {
		float far = UV.x - 1.0;
		float side = UV.y - 1.0;
		float part = info.r;
		float is_in = info.b > 0.5 ? part * 0.75 : step(far, part);
		// 兩層雜訊往不同方向流，看起來像底下在燒。
		float slow = textureLod(noise_tex, at / 1100.0 + vec2(TIME * 0.012, -TIME * 0.008), 0.0).r;
		float fast = textureLod(noise_tex, at / 520.0 - vec2(TIME * 0.02, TIME * 0.024), 0.0).g;
		float heat = slow * 0.55 + fast * 0.45;
		float vein = 1.0 - smoothstep(0.0, 0.055, abs(heat - 0.5));
		float rim = smoothstep(0.7, 1.0, max(far, side));
		float front = info.b > 0.5 ? 0.0 : smoothstep(part - 0.13, part, far) * step(far, part);
		float late = smoothstep(0.78, 1.0, part);

		vec3 body = mix(vec3(0.86, 0.12, 0.12), vec3(1.0, 0.27, 0.16), is_in);
		float solid = mix(0.25, 0.42, is_in) + (heat - 0.5) * 0.12 + rim * 0.16 + late * 0.08;
		vec3 glow = vec3(1.0, 0.42, 0.16) * vein * mix(0.10, 0.34, is_in);
		glow += vec3(1.0, 0.55, 0.26) * front * (0.45 + 0.35 * fast);
		glow += vec3(0.9, 0.22, 0.12) * rim * 0.16;
		if (info.g > 0.5) {
			body = vec3(1.0, 0.5, 0.92);
			solid = 0.12 + rim * 0.1;
			glow = vec3(1.0, 0.55, 0.9) * (vein * 0.05 + front * 0.12);
		}
		COLOR = vec4(body * solid + glow, solid);
	}
}
