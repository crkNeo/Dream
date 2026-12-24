shader_type canvas_item;
// 往上衝的黑影柱：中間是黑的，邊緣是紫色的火舌。
render_mode unshaded;

uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float progress = 0.0;
uniform float wide = 30.0;
uniform float tall = 90.0;
uniform float phase = 0.0;
uniform vec3 core = vec3(0.02, 0.008, 0.045);
uniform vec3 vein = vec3(0.20, 0.07, 0.42);
uniform vec3 rim = vec3(0.58, 0.28, 1.0);
uniform vec3 tip = vec3(0.95, 0.78, 1.0);

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 at = floor(local) + 0.5;
	float up = -at.y / tall;
	float side = at.x / wide;
	float rise = 1.0 - pow(1.0 - clamp(progress * 2.4, 0.0, 1.0), 3.0);
	float die = smoothstep(0.35, 1.0, progress);
	vec2 flow = vec2(at.x * 1.7, at.y + progress * 210.0) + phase * 83.0;
	float n = textureLod(noise_tex, flow / vec2(1500.0, 5200.0), 0.0).r;
	float fine = textureLod(noise_tex, flow / vec2(640.0, 2300.0) + 0.37, 0.0).g;
	float flame = n * 0.65 + fine * 0.35;
	float body = 1.0 - abs(side) * (1.0 + up * 0.7);
	float value = body * 1.15 + flame * 0.85 - 0.55 - up * 0.55 / max(rise, 0.05) - die * 1.25;
	// 底部是橢圓，貼著地面。
	float foot = at.y - sqrt(max(1.0 - side * side, 0.0)) * wide * 0.32;
	if (value < 0.0 || foot > 0.0 || abs(side) > 1.0) {
		discard;
	}
	vec3 color = core;
	color = mix(color, vein, smoothstep(0.55, 0.75, fine) * 0.8);
	color = mix(rim, color, smoothstep(0.08, 0.20, value));
	color = mix(tip, color, smoothstep(0.0, 0.07, value));
	// 中間半透明，後面的敵人和紅色預告才看得到，只有邊緣是實的。
	float solid = 1.0 - smoothstep(0.10, 0.34, value);
	COLOR = vec4(color, mix(0.42, 0.95, solid));
}
