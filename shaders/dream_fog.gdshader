shader_type canvas_item;
// 空氣裡的霧。會被燈照亮，也會被房子擋住，所以看得到一束一束的光。
render_mode unshaded, blend_add;

#include "res://shaders/dream_light.gdshaderinc"

uniform float density = 1.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 pixel = floor(world) + 0.5;
	vec2 drift = vec2(TIME * 7.0, TIME * 1.5);
	vec2 q = pixel * vec2(1.0, 2.0);
	float fog = noise_at(q + drift, 74.0, 2) * 0.5 + noise_at(q - drift * 1.6, 31.0, 1) * 0.32 + noise_at(q + drift * 2.0, 12.0, 0) * 0.18;
	fog = smoothstep(0.25, 0.8, fog);
	float grain = noise_at(pixel * 1.7, 1.0, 1);
	vec3 sum = texelFetch(light_tex, ivec2(LAST - 1, 0), 0).rgb * 0.05;
	int light_count = int(texelFetch(light_tex, ivec2(LAST, 0), 0).r + 0.5);
	for (int i = 0; i < light_count; i++) {
		vec4 place = texelFetch(light_tex, ivec2(i, 0), 0);
		vec2 screen = vec2(place.x - place.y, (place.x + place.y) * 0.5 - place.z);
		if (abs(pixel.x - screen.x) > place.w * 1.3 || abs(pixel.y - screen.y) > place.w) {
			continue;
		}
		vec4 tint = texelFetch(light_tex, ivec2(i, 1), 0);
		vec4 kind = texelFetch(light_tex, ivec2(i, 2), 0);
		float glow = 0.0;
		for (int k = 0; k < 3; k++) {
			// 視線上由低到高取三個點。
			float z = (float(k) + grain) * 22.0;
			vec3 p = vec3(pixel.y + z + pixel.x * 0.5, pixel.y + z - pixel.x * 0.5, z);
			vec3 way = place.xyz - p;
			float far = length(way) / place.w;
			if (far >= 1.0) {
				continue;
			}
			float power = (1.0 - far) * (1.0 - far) / (1.0 + 12.0 * far * far);
			if (kind.x > 2.5) {
				power *= 0.1 + 0.9 * smoothstep(0.35, 0.8, normalize(way).z);
			} else if (kind.x > 0.5) {
				power *= window_light(p, place.xyz, kind, grain) * 1.6;
			}
			if (power > 0.01) {
				power *= block_shadow(p, place.xyz, grain, 2.0, 0.8, 9);
			}
			glow += power;
		}
		sum += tint.rgb * tint.a * glow * 0.072;
	}
	// 燈多的地方霧也不會蓋掉人。
	sum /= 1.0 + 1.6 * max(sum.r, max(sum.g, sum.b));
	COLOR = vec4(sum * (0.35 + fog * 0.9) * density, 1.0);
}
