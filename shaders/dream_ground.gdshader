shader_type canvas_item;
// 地面、路緣、斷崖與夢底的雲海。材質由 cell_tex 決定，圖都是立體零件算出來的。
render_mode unshaded;

#include "res://shaders/dream_light.gdshaderinc"

// r 是材質（0 空、1 柏油、2 水泥、3 草、4 磚、5 沙、6 人行道、7 石板、8 泥土），g 是標線。
uniform sampler2D cell_tex : filter_nearest, repeat_disable;
uniform sampler2D ground_albedo : filter_nearest, repeat_disable;
uniform sampler2D ground_normal : filter_nearest, repeat_disable;
uniform sampler2D ground_data : filter_nearest, repeat_disable; // 高低、角落暗度、粗糙度
uniform sampler2D cliff_albedo : filter_nearest, repeat_disable;
uniform sampler2D cliff_normal : filter_nearest, repeat_disable;
uniform vec2 view_center = vec2(0.0);

const float CURB = 3.0; // 馬路比人行道低多少
const float CLIFF = 92.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

ivec2 cell_at(vec2 ground) {
	ivec2 at = ivec2(floor(ground / 32.0));
	ivec2 size = textureSize(cell_tex, 0);
	if (at.x < 0 || at.y < 0 || at.x >= size.x || at.y >= size.y) {
		return ivec2(0, 0);
	}
	vec4 cell = texelFetch(cell_tex, at, 0);
	return ivec2(int(cell.r * 255.0 + 0.5), int(cell.g * 255.0 + 0.5));
}

vec2 to_ground(vec2 screen) {
	return vec2(screen.y + screen.x * 0.5, screen.y - screen.x * 0.5);
}

bool is_low(int kind) {
	return kind == 1 || kind == 2;
}

// 邊緣被啃掉幾像素，不會是一條直線。
int solid_at(vec2 g) {
	int kind = cell_at(g).x;
	if (kind == 0) {
		return 0;
	}
	vec2 bite = vec2(noise_at(g, 7.0, 0), noise_at(g + 31.0, 7.0, 1)) * 9.0 - 4.5;
	return cell_at(g + bite).x == 0 ? 0 : kind;
}

ivec2 tile_at(int kind, vec2 pixel) {
	ivec2 corner = ivec2(((kind - 1) % 2) * 512, ((kind - 1) / 2) * 256);
	return corner + ivec2(int(mod(floor(pixel.x), 512.0)), int(mod(floor(pixel.y), 256.0)));
}

vec3 paint_at(int mark, vec2 g, out bool line) {
	vec2 f = mod(g, 32.0);
	line = false;
	if (mark == 1) {
		line = f.y > 28.4 && mod(g.x, 44.0) < 25.0;
	} else if (mark == 2) {
		line = f.x > 28.4 && mod(g.y, 44.0) < 25.0;
	} else if (mark == 3) {
		line = mod(g.x, 13.0) < 6.5 && f.y > 3.0 && f.y < 29.0;
	} else if (mark == 4) {
		line = mod(g.y, 13.0) < 6.5 && f.x > 3.0 && f.x < 29.0;
	} else if (mark == 5) {
		line = f.x < 2.4;
	} else if (mark == 6) {
		line = f.y < 2.4;
	}
	return mark <= 2 ? vec3(0.86, 0.7, 0.36) : vec3(0.78, 0.78, 0.82);
}

float cloud_at(vec2 q) {
	return noise_at(q, 120.0, 0) * 0.5 + noise_at(q + 40.0, 52.0, 1) * 0.28 + noise_at(q, 22.0, 2) * 0.15 + noise_at(q + 9.0, 9.0, 0) * 0.07;
}

// 夢底：遠處城鎮的燈火、一層被月光照亮的雲海。
vec3 abyss_at(vec2 pixel) {
	vec2 deep = pixel - view_center * 0.35;
	vec3 color = mix(vec3(0.004, 0.005, 0.016), vec3(0.012, 0.01, 0.036), clamp((pixel.y - view_center.y) / 360.0 + 0.5, 0.0, 1.0));
	vec2 town = deep * vec2(1.0, 2.0);
	vec2 block = floor(town / 7.0);
	float pick = fract(sin(dot(block, vec2(12.99, 78.23))) * 437.58);
	float district = smoothstep(0.55, 0.8, noise_at(town, 90.0, 2));
	if (pick > 0.93 && district > 0.0) {
		vec2 dot_at = mod(floor(deep * vec2(1.0, 2.0)), 7.0);
		float blink = 0.6 + 0.4 * sin(TIME * (0.4 + pick) + pick * 90.0);
		color += (dot_at.x < 1.0 && dot_at.y < 2.0 ? 1.0 : 0.0) * vec3(0.5, 0.26, 0.09) * district * blink;
	}
	vec2 q = (pixel - view_center * 0.55) * vec2(1.0, 2.1);
	vec2 drift = vec2(TIME * 5.0, TIME * 1.2);
	float thick = cloud_at(q + drift);
	float toward = cloud_at(q + drift + vec2(-11.0, -14.0));
	float body = smoothstep(0.44, 0.74, thick);
	float rim = clamp((thick - toward) * 5.0 + 0.28, 0.0, 1.0);
	color = mix(color, vec3(0.018, 0.017, 0.05) + vec3(0.052, 0.06, 0.15) * rim, body * 0.9);
	return color;
}

void fragment() {
	vec2 pixel = floor(world) + 0.5;
	float grain = grain_at(pixel);
	float z = 0.0;
	vec2 g = to_ground(pixel);
	int kind = solid_at(g);
	vec3 side = vec3(0.0);
	if (kind == 0 || is_low(kind)) {
		// 比較低的馬路：先看路緣有沒有擋住，再看路面。
		vec2 before = g;
		kind = 0;
		for (int i = 1; i <= 3; i++) {
			z = -float(i);
			vec2 next = to_ground(pixel + vec2(0.0, z));
			int found = solid_at(next);
			if (found > 0 && !is_low(found)) {
				kind = found;
				g = next;
				side = floor(before.y / 32.0) != floor(next.y / 32.0) ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
				break;
			}
			before = next;
			if (i == 3 && is_low(found)) {
				kind = found;
				g = next;
			}
		}
	}

	if (kind > 0) {
		int mark = cell_at(g).y;
		vec2 flat_pixel = pixel + vec2(0.0, z);
		// 草、沙和石板的交界打散，其他保持整齊。
		vec2 shift = vec2(noise_at(g, 8.0, 1), noise_at(g + 71.0, 8.0, 2)) - 0.5;
		int soft = cell_at(g + shift * 17.0).x;
		if (soft > 0 && !is_low(kind) && !is_low(soft) && kind != 6 && soft != 6) {
			kind = soft;
		}
		ivec2 at = tile_at(kind, flat_pixel);
		vec3 albedo = texelFetch(ground_albedo, at, 0).rgb;
		vec3 normal = normalize(texelFetch(ground_normal, at, 0).rgb * 2.0 - 1.0);
		vec3 data = texelFetch(ground_data, at, 0).rgb;
		float rough = data.b;
		float shade = data.g;
		// 大塊的明暗和色差，看不出圖在重複。
		float big = noise_at(g, 83.0, 0);
		float mid = noise_at(g + 17.0, 31.0, 2);
		albedo *= mix(vec3(0.84, 0.88, 1.02), vec3(1.12, 1.06, 0.98), big) * (0.88 + 0.24 * mid);
		float water = 0.0;
		if (is_low(kind)) {
			bool line = false;
			vec3 paint = paint_at(mark, g, line);
			if (line && data.r * 0.9 + noise_at(g, 3.1, 2) * 0.55 + mid * 0.25 > 0.55) {
				albedo = mix(albedo, paint, 0.72);
				rough = 0.55;
			}
			// 低的地方積水，水邊的路面是濕的。
			float hollow = noise_at(g + 37.0, 47.0, 1) * 0.72 + noise_at(g, 15.0, 0) * 0.28 - (data.r - 0.5) * 0.5;
			float level = kind == 1 ? 0.675 : 0.735;
			float wet = smoothstep(level - 0.16, level, hollow);
			water = smoothstep(level, level + 0.02, hollow);
			// 水邊一圈細細的亮線。
			float shore = smoothstep(level - 0.006, level + 0.004, hollow) * (1.0 - smoothstep(level + 0.006, level + 0.018, hollow));
			rough = mix(rough, 0.05, shore);
			albedo *= mix(1.0, 0.52, wet);
			rough = mix(max(rough, 0.45), 0.3, wet);
			normal = normalize(mix(normal, vec3(0.0, 0.0, 1.0), wet * 0.6));
			vec2 ripple = vec2(noise_at(g + TIME * 5.0, 6.0, 0), noise_at(g - TIME * 4.0, 6.0, 1)) - 0.5;
			normal = normalize(mix(normal, vec3(ripple * 0.07, 1.0), water));
			// 靠近路緣的水溝比較髒。
			vec2 gutter = vec2(5.0, 0.0);
			if (!is_low(cell_at(g - gutter.xy).x) || !is_low(cell_at(g - gutter.yx).x)) {
				albedo *= 0.72;
				shade *= 0.8;
			}
		} else {
			// 路緣石：靠馬路的一條，顏色淺，每 16 像素一道縫。
			vec2 reach = vec2(5.0, 0.0);
			bool on_x = is_low(cell_at(g + reach.xy).x) || is_low(cell_at(g - reach.xy).x);
			bool on_y = is_low(cell_at(g + reach.yx).x) || is_low(cell_at(g - reach.yx).x);
			if (on_x || on_y) {
				float along = mod(on_x ? g.y : g.x, 16.0);
				float speck = noise_at(g, 1.4, 2);
				albedo = vec3(0.56, 0.55, 0.6) * (0.82 + 0.3 * speck) * (along < 1.0 ? 0.55 : 1.0);
				normal = vec3(0.0, 0.0, 1.0);
				rough = 0.7;
				shade = 1.0;
			}
			if (side.x + side.y > 0.5) {
				normal = side;
				albedo *= 0.85;
				shade = 0.75;
			}
		}
		shade *= ground_shade(g);
		vec3 p = vec3(g, z + 1.0);
		Lit lit = light_at(p, normal, kind == 3 ? 0.35 : 0.1, 5.0, shade, rough, pixel);
		vec3 result = to_linear(albedo) * lit.diffuse * (1.0 - water * 0.75) + lit.shine * (0.3 + water * 0.5);
		if (is_low(kind) && rough < 0.5 && texelFetch(light_tex, ivec2(LAST - 1, 1), 0).b > 0.001) {
			float mirror = max(water * 0.5, (1.0 - smoothstep(0.2, 0.5, rough)) * 0.16);
			result += mirror_at(p, normalize(mix(normal, vec3(0.0, 0.0, 1.0), 0.86)), water > 0.5 ? 0.22 : 0.75) * mirror;
		}
		COLOR = vec4(to_screen(result), 1.0);
	} else {
		vec3 result = abyss_at(pixel);
		// 往正上方找地面，找得到就是斷崖的側面。
		float depth = 0.0;
		vec2 edge = vec2(0.0);
		for (int i = 1; i <= 32; i++) {
			float d = float(i) * 3.0;
			vec2 up = to_ground(pixel - vec2(0.0, d));
			if (cell_at(up).x > 0 && solid_at(up) > 0) {
				depth = d;
				edge = up;
				for (int k = 1; k <= 2; k++) {
					vec2 nearer = to_ground(pixel - vec2(0.0, d - float(k)));
					if (solid_at(nearer) == 0) {
						break;
					}
					depth = d - float(k);
					edge = nearer;
				}
				break;
			}
		}
		if (depth > 0.0 && depth < CLIFF) {
			bool faces_y = solid_at(edge + vec2(0.0, 5.0)) == 0 && (solid_at(edge + vec2(5.0, 0.0)) > 0 || fract(edge.y / 32.0) > fract(edge.x / 32.0));
			float along = faces_y ? edge.x : edge.y;
			ivec2 at = ivec2(int(mod(floor(along), 256.0)), int(depth) - 1 + (faces_y ? 0 : 92));
			vec4 wall = texelFetch(cliff_albedo, at, 0);
			if (wall.a > 0.5) {
				vec3 normal = normalize(texelFetch(cliff_normal, at, 0).rgb * 2.0 - 1.0);
				Lit lit = light_at(vec3(edge + (faces_y ? vec2(0.0, 6.0) : vec2(6.0, 0.0)), -depth), normal, 0.2, 8.0, 1.0, 0.9, pixel);
				float fall = depth / CLIFF;
				// 雲海透上來的紫光，越下面越亮。
				vec3 under = vec3(0.1, 0.075, 0.24) * (0.35 + fall) * (0.6 + 0.4 * clamp(normal.x + normal.y, 0.0, 1.0));
				vec3 rock = to_linear(wall.rgb) * (lit.diffuse * (1.0 - fall * 0.5) + under);
				result = mix(rock, result, smoothstep(0.35, 1.0, fall) * 0.6);
			}
		}
		COLOR = vec4(to_screen(result), 1.0);
	}
}
