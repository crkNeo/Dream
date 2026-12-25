shader_type canvas_item;
// 房子、樹、車。每個像素都有朝向、高度、角落暗度、自發光、粗糙度、金屬感與搖晃程度。
render_mode unshaded;

#include "res://shaders/dream_light.gdshaderinc"

uniform sampler2D normal_tex : filter_nearest, repeat_disable;
uniform sampler2D data_tex : filter_nearest, repeat_disable; // 高度、角落暗度、自發光
uniform float dim = 1.0; // 夢的規則「越來越暗」：窗戶和燈罩自己發的光
uniform sampler2D extra_tex : filter_nearest, repeat_disable; // 粗糙度、金屬感、搖晃程度

varying flat vec2 origin;
varying vec2 local;
varying vec4 painted;

void vertex() {
	origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	local = VERTEX;
	painted = COLOR;
}

void fragment() {
	vec2 at = floor(local) + 0.5;
	vec2 uv = UV;
	// 風：一陣一陣吹過，越高的葉子動得越多。
	float gust = noise_at(origin + at + vec2(-TIME * 26.0, -TIME * 9.0), 70.0, 0);
	float wave = sin(TIME * 2.1 + origin.x * 0.05 + at.y * 0.11) * 0.8 + (gust - 0.4) * 2.6;
	vec2 blown = UV + vec2(floor(wave * clamp(-at.y / 60.0, 0.15, 1.0) + 0.5) * TEXTURE_PIXEL_SIZE.x, 0.0);
	if (max(texture(extra_tex, UV).b, texture(extra_tex, blown).b) > 0.2) {
		uv = blown;
	}
	vec4 base = texture(TEXTURE, uv);
	if (base.a < 0.01) {
		discard;
	}
	vec3 data = texture(data_tex, uv).rgb;
	vec3 extra = texture(extra_tex, uv).rgb;
	vec3 normal = normalize(texture(normal_tex, uv).rgb * 2.0 - 1.0);
	float z = data.r * 255.0;
	vec2 screen = origin + at + vec2(0.0, z);
	vec3 p = vec3(screen.y + screen.x * 0.5, screen.y - screen.x * 0.5, z);
	bool leafy = extra.b > 0.05;
	p += normal * vec3(5.0, 5.0, 2.0);
	Lit lit = light_at(p, normal, leafy ? 0.55 : 0.12, leafy ? 22.0 : 6.0, data.g, extra.r, origin + at);
	vec3 color = to_linear(base.rgb);
	vec3 result = color * lit.diffuse * (1.0 - extra.g * 0.45);
	result += lit.shine * mix(vec3(1.0), color * 2.0 + 0.25, extra.g);
	if (extra.r < 0.1 && extra.g > 0.6) {
		// 暗著的玻璃：映出夜空和一道斜斜的反光。
		float streak = smoothstep(0.62, 0.7, fract((at.x + at.y * 0.8 + z * 0.3) / 23.0));
		result += texelFetch(light_tex, ivec2(LAST - 1, 1), 0).rgb * (0.05 + 0.09 * streak);
	}
	result = mix(result, color * 2.3 * dim, data.b);
	COLOR = vec4(to_screen(result), base.a * painted.a);
}
