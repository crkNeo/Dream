shader_type canvas_item;
// 特效過後留在地上的痕跡：墨漬、燒焦、燈光的餘溫、一道擦痕。慢慢乾掉、冷掉。
render_mode unshaded, blend_premul_alpha;

const int INK = 0;
const int BURN = 1;
const int WARM = 2;
const int STREAK = 3;

uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform int kind = 0;
uniform float progress = 0.0;
uniform float reach = 48.0;
uniform float aim = 0.0;
uniform float phase = 0.0;
uniform vec3 body : source_color = vec3(0.1);
uniform vec3 ember : source_color = vec3(1.0);

varying vec2 local;

float grain(vec2 p, int channel) {
	vec4 n = textureLod(noise_tex, p / 256.0, 0.0);
	return channel == 0 ? n.r : n.g;
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 at = floor(local) + 0.5;
	vec2 g = vec2(at.y + at.x * 0.5, at.y - at.x * 0.5);
	float r = length(g) / reach;
	float a = atan(g.y, g.x);
	vec2 around = vec2(cos(a), sin(a));
	float rough = grain(g * 0.9 + phase * 97.0, 0);
	float edge = grain(around * 11.0 + phase * 61.0, 1);
	float dither = fract(at.x * 0.5 + at.y * at.y * 0.75);
	float old = smoothstep(0.35, 1.0, progress);
	float solid = 0.0;
	vec3 color = body;
	vec3 light = vec3(0.0);
	if (kind == INK) {
		// 往外甩出去的墨：幾條長、大部分短，旁邊還有幾滴。
		float finger = 0.42 + 0.75 * pow(edge, 2.2);
		solid = step(r, finger) * step(0.2, rough + (finger - r) * 2.0);
		float drops = step(0.80, grain(g * 0.55 + phase * 31.0, 1)) * step(r, 0.98) * step(finger, r);
		solid = max(solid, drops);
		// 還沒乾的時候有光澤。
		float wet = 1.0 - smoothstep(0.0, 0.45, progress);
		color = mix(body, ember, smoothstep(0.55, 0.75, rough) * (0.35 + 0.65 * wet));
		light = ember * step(0.78, rough) * wet * 0.5;
		solid *= 0.9;
	} else if (kind == BURN) {
		float rim = 0.70 + 0.32 * (edge - 0.3);
		solid = (1.0 - smoothstep(rim * 0.55, rim, r)) * (0.55 + 0.4 * rough);
		// 燒過的邊慢慢往外走，一路暗下去。
		float line = 1.0 - smoothstep(0.0, 0.09, abs(r - rim * (0.78 + 0.22 * progress)));
		float hot = pow(1.0 - progress, 1.6);
		float speck = step(0.62, grain(g * 2.1 + phase * 13.0, 1));
		light = ember * (line * step(0.42, rough) + speck * step(r, rim) * 0.7) * hot;
	} else if (kind == WARM) {
		float fall = max(1.0 - r, 0.0);
		light = ember * (fall * fall * 0.55 + step(0.72, rough) * fall * 0.35) * pow(1.0 - progress, 1.4);
		light = floor(light * 7.0 + dither * 0.9) / 7.0;
	} else {
		vec2 way = vec2(cos(aim), sin(aim));
		float along = dot(g, way) / reach;
		float side = abs(g.x * way.y - g.y * way.x);
		float thin = (1.0 - along * along) * 5.0 * (0.4 + rough);
		solid = step(abs(along), 1.0) * step(side, thin) * 0.8;
		light = ember * step(abs(along), 1.0) * step(side, thin * 0.45) * pow(1.0 - progress, 2.0);
	}
	float dry = grain(g * 2.7 + phase * 19.0, 1) * 0.8 + rough * 0.4;
	solid *= step(dry, 1.2 - old * 1.2);
	light *= 1.0 - old;
	COLOR = vec4(color * solid + light, solid);
}
