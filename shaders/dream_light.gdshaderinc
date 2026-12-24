// 夢境光影第二版：地面、房子、角色共用同一套計算，全部在線性空間算完再轉回畫面。
// 座標是地面座標（一格 32），z 是離地高度，單位都是像素。鏡頭固定從 (1,1,1) 方向看過來。

uniform sampler2D light_tex : filter_nearest, repeat_disable; // 每盞燈一欄：位置與半徑、顏色、種類
uniform sampler2D body_tex : filter_nearest, repeat_disable; // 會擋光的角色：位置、半徑、高度
uniform sampler2D block_tex : filter_linear, repeat_disable; // 會擋光的東西，一格分成 8×8：頂高、底高
uniform sampler2D noise_tex : filter_linear, repeat_enable;
// light_tex 最後兩欄放整體設定：第 47 欄是燈數與角色數，第 46 欄是環境光與月光。

const int LAST = 47;
const float BLOCK_SIZE = 4.0;
const vec3 EYE = vec3(0.57735);
// 月光從畫面左上方照下來。
const vec3 MOON_WAY = vec3(-0.6386, 0.1916, 0.7453);

float noise_at(vec2 p, float size, int channel) {
	vec2 q = p / size;
	vec2 cell = floor(q);
	vec2 f = q - cell;
	f = f * f * (3.0 - 2.0 * f);
	vec4 n = textureLod(noise_tex, (cell + f + 0.5) / 256.0, 0.0);
	return channel == 0 ? n.r : (channel == 1 ? n.g : n.b);
}

// 均勻的細顆粒，用來打散取樣，不會出現網點。
float grain_at(vec2 pixel) {
	return fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
}

vec3 to_linear(vec3 c) {
	return c * c * (c * 0.3 + 0.7);
}

// 亮部慢慢壓回來，保留顏色，再轉回畫面用的數值。
vec3 to_screen(vec3 c) {
	float peak = max(max(c.r, c.g), max(c.b, 0.0001));
	float soft = peak < 0.45 ? peak : 0.45 + 0.52 * (1.0 - exp(-(peak - 0.45) * 0.95));
	c *= soft / peak;
	c = mix(c, vec3(soft), smoothstep(1.5, 8.0, peak) * 0.22);
	return pow(max(c, vec3(0.0)), vec3(0.4545));
}

vec2 block_at(vec2 ground) {
	vec2 size = vec2(textureSize(block_tex, 0));
	vec2 uv = ground / BLOCK_SIZE / size;
	if (uv.x <= 0.0 || uv.y <= 0.0 || uv.x >= 1.0 || uv.y >= 1.0) {
		return vec2(0.0);
	}
	return textureLod(block_tex, uv, 0.0).rg * 255.0;
}

// 從這一點往光源走，途中離遮蔽物越近越暗，遠處的影子邊緣自然變柔。
float block_shadow(vec3 p, vec3 lamp, float grain, float skip, float size, int most) {
	vec3 way = lamp - p;
	float far = length(way.xy);
	if (far < skip + 4.0) {
		return 1.0;
	}
	float lit = 1.0;
	int steps = min(int(clamp((far - skip) / 6.0, 5.0, 22.0)), most);
	for (int i = 0; i < steps; i++) {
		float walked = skip + (far - skip - 4.0) * (float(i) + 0.4 + grain * 0.35) / float(steps);
		vec3 q = p + way * (walked / far);
		vec2 wall = block_at(q.xy);
		if (wall.x < 1.0) {
			continue;
		}
		float gap = max(q.z - wall.x, wall.y - q.z);
		float open = 0.5 + 0.5 * gap / max(size * walked / far * 10.0, 1.2);
		if (wall.y > 6.0) {
			// 樹冠漏下來的光點。
			open = max(open, smoothstep(0.52, 0.8, noise_at(q.xy + q.z, 5.0, 1)) * 0.75);
		}
		lit = min(lit, open);
		if (lit <= 0.0) {
			return 0.0;
		}
	}
	return smoothstep(0.0, 1.0, lit);
}

float body_shadow(vec3 p, vec3 lamp, float skip, int body_count) {
	float lit = 1.0;
	vec2 way = lamp.xy - p.xy;
	float len2 = max(dot(way, way), 1.0);
	for (int i = 0; i < body_count; i++) {
		vec4 body = texelFetch(body_tex, ivec2(i, 0), 0);
		vec2 offset = body.xy - p.xy;
		if (dot(offset, offset) < skip * skip) {
			continue;
		}
		float t = dot(offset, way) / len2;
		if (t <= 0.0 || t >= 1.0) {
			continue;
		}
		float gap = length(offset - way * t);
		float soft = 1.0 + 3.0 * t;
		float over = mix(p.z, lamp.z, t) - body.w;
		float cover = (1.0 - smoothstep(body.z - soft, body.z + soft, gap)) * (1.0 - smoothstep(-6.0, 3.0, over));
		lit = min(lit, 1.0 - cover * 0.94);
	}
	return lit;
}

// 站在牆邊、車邊的地方比較暗。
float ground_shade(vec2 g) {
	float near = 0.0;
	near += step(3.0, block_at(g + vec2(-5.0, 0.0)).x) + step(3.0, block_at(g + vec2(0.0, -5.0)).x);
	near += step(3.0, block_at(g + vec2(5.0, 0.0)).x) + step(3.0, block_at(g + vec2(0.0, 5.0)).x);
	near += 0.6 * (step(3.0, block_at(g + vec2(-10.0, -3.0)).x) + step(3.0, block_at(g + vec2(-3.0, -10.0)).x));
	return 1.0 - min(near * 0.2, 0.62);
}

// 窗戶照出來的光：從屋裡穿過窗框，落在地上是一格一格的。
float window_light(vec3 p, vec3 place, vec4 kind, float grain) {
	bool faces_y = kind.x < 1.5;
	float out_gap = faces_y ? p.y - place.y : p.x - place.x;
	if (out_gap < 0.5) {
		return 0.0;
	}
	float along = faces_y ? p.x - place.x : p.y - place.y;
	float back = 30.0;
	float t = back / (back + out_gap);
	float u = along * t;
	float v = (p.z - place.z - 36.0) * t + 36.0;
	float blur = 0.9 + out_gap * 0.05;
	float inside = (1.0 - smoothstep(kind.y - blur, kind.y + blur, abs(u))) * (1.0 - smoothstep(kind.z - blur, kind.z + blur, abs(v)));
	float bars = min(smoothstep(0.2, 1.0 + blur, abs(u)), smoothstep(0.2, 1.0 + blur, abs(v)));
	return inside * mix(1.0, bars, 0.75);
}

struct Lit {
	vec3 diffuse;
	vec3 shine;
};

// normal 是朝向，soft 是背光面也吃到多少光（葉子、布料），skip 是自己不擋自己的距離。
// shade 是角落的暗度，rough 是粗糙度，越小反光越銳利。
Lit light_at(vec3 p, vec3 normal, float soft, float skip, float shade, float rough, vec2 pixel) {
	float grain = grain_at(pixel);
	vec2 counts = texelFetch(light_tex, ivec2(LAST, 0), 0).rg;
	int light_count = int(counts.r + 0.5);
	int body_count = int(counts.g + 0.5);
	int shadow_count = int(texelFetch(light_tex, ivec2(LAST, 0), 0).b + 0.5);
	vec3 sky = texelFetch(light_tex, ivec2(LAST - 1, 0), 0).rgb;
	vec3 moon = texelFetch(light_tex, ivec2(LAST - 1, 1), 0).rgb;
	Lit lit;
	// 上方是夜空的藍，下方是夢底透上來的紫。
	lit.diffuse = sky * mix(vec3(0.95, 0.62, 1.15), vec3(1.0), clamp(normal.z * 0.5 + 0.55, 0.0, 1.0)) * shade;
	lit.shine = vec3(0.0);
	float sharp = mix(140.0, 5.0, sqrt(rough));
	float gloss = (1.0 - rough) * (1.0 - rough);

	float moon_face = mix(max(dot(normal, MOON_WAY), 0.0), 0.5 + 0.5 * dot(normal, MOON_WAY), soft * 0.6);
	if (moon.b > 0.001 && moon_face > 0.01) {
		float open = block_shadow(p, p + MOON_WAY * 150.0, grain, skip, 0.55, 16);
		open *= body_shadow(p, p + MOON_WAY * 150.0, max(skip * 0.8, 3.0), body_count);
		// 雲的影子慢慢飄過。
		float cloud = 0.55 + 0.6 * smoothstep(0.3, 0.7, noise_at(p.xy + vec2(TIME * 6.0, TIME * 2.0), 150.0, 2));
		lit.diffuse += moon * moon_face * open * cloud;
		lit.shine += moon * open * cloud * gloss * pow(max(dot(normal, normalize(MOON_WAY + EYE)), 0.0), sharp) * 3.0;
	}

	for (int i = 0; i < light_count; i++) {
		vec4 place = texelFetch(light_tex, ivec2(i, 0), 0);
		vec3 way = place.xyz - p;
		float far = length(way);
		if (far >= place.w * 1.5) {
			continue;
		}
		vec4 tint = texelFetch(light_tex, ivec2(i, 1), 0);
		vec4 kind = texelFetch(light_tex, ivec2(i, 2), 0);
		vec3 dir = way / max(far, 0.001);
		vec3 color = tint.rgb * tint.a;
		// 打到地面和牆再散開的光，不看遮蔽，很淡。
		float spread = max(1.0 - far / (place.w * 1.5), 0.0);
		lit.diffuse += color * spread * spread * 0.06 * shade * (0.75 + 0.25 * dot(normal, dir));
		float edge = 1.0 - pow(min(far / place.w, 1.0), 4.0);
		float power = edge * edge / (1.0 + 11.0 * far * far / (place.w * place.w));
		if (kind.x > 2.5) {
			// 路燈有燈罩，光往下照。
			power *= 0.22 + 0.78 * smoothstep(-0.1, 0.5, dir.z);
		}
		float face = max(dot(normal, dir), 0.0);
		face = mix(face, 0.55 + 0.45 * dot(normal, dir), soft);
		if (power * face < 0.004 && gloss < 0.2) {
			continue;
		}
		if (kind.x > 0.5 && kind.x < 2.5) {
			power *= 0.18 + 1.7 * window_light(p, place.xyz, kind, grain);
		}
		if (i < shadow_count) {
			power *= block_shadow(p, place.xyz, grain, skip, 0.8, 22);
			power *= body_shadow(p, place.xyz, max(skip * 0.8, 3.0), body_count);
		}
		lit.diffuse += color * power * max(face, 0.0) * mix(shade, 1.0, 0.45);
		float glint = pow(max(dot(normal, normalize(dir + EYE)), 0.0), sharp);
		lit.shine += color * power * glint * gloss * 4.0;
	}
	return lit;
}

// 水面和濕地映出來的東西：沿著反射方向找燈、亮著的窗和牆。
vec3 mirror_at(vec3 p, vec3 normal, float blur) {
	vec3 way = reflect(-EYE, normal);
	int light_count = int(texelFetch(light_tex, ivec2(LAST, 0), 0).r + 0.5);
	vec3 sky = texelFetch(light_tex, ivec2(LAST - 1, 0), 0).rgb;
	float wall_at = 400.0;
	for (int i = 1; i <= 14; i++) {
		float walked = float(i) * 9.0;
		vec3 q = p + way * walked;
		vec2 wall = block_at(q.xy);
		if (q.z > wall.y && q.z < wall.x) {
			wall_at = walked;
			break;
		}
	}
	// 沒有被牆擋住就映出夜空和飄過的雲。
	float cloud = noise_at((p.xy + way.xy * 60.0) + vec2(TIME * 5.0, TIME * 2.0), 46.0, 2);
	vec3 seen = wall_at < 399.0 ? sky * 0.3 : sky * (0.35 + 2.1 * smoothstep(0.35, 0.8, cloud));
	for (int i = 0; i < light_count; i++) {
		vec4 place = texelFetch(light_tex, ivec2(i, 0), 0);
		vec4 tint = texelFetch(light_tex, ivec2(i, 1), 0);
		vec4 kind = texelFetch(light_tex, ivec2(i, 2), 0);
		vec3 offset = place.xyz - p;
		if (kind.x > 0.5 && kind.x < 2.5) {
			bool faces_y = kind.x < 1.5;
			float reach = faces_y ? offset.y / way.y : offset.x / way.x;
			if (reach < 2.0 || reach > wall_at + 14.0) {
				continue;
			}
			vec3 q = way * reach - offset;
			float u = abs(faces_y ? q.x : q.y);
			float soft = 1.0 + blur * 9.0;
			seen += tint.rgb * tint.a * (1.0 - smoothstep(kind.y - soft, kind.y + soft, u)) * (1.0 - smoothstep(kind.z - soft, kind.z + soft, abs(q.z))) * 0.8;
			continue;
		}
		float reach = dot(offset, way);
		if (reach < 2.0 || reach > wall_at + 20.0) {
			continue;
		}
		vec3 miss = offset - way * reach;
		miss.z *= mix(0.8, 0.3, blur); // 濕地上的倒影會往下拉長。
		float size = 4.0 + blur * 26.0;
		float hit = max(1.0 - dot(miss, miss) / (size * size), 0.0);
		seen += tint.rgb * tint.a * hit * hit * mix(1.3, 0.22, blur);
	}
	return seen;
}
