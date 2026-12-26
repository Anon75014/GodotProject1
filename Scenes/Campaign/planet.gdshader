shader_type canvas_item;
// The planet and its air, on a square of 2 x 1190 units. The planet's radius is 1000.
// Few colors, steps of light and dithering give it a pixel look.

const float AIR = 1.19;
const float PIXELS = 560.0; // Across the planet.
const vec3 LAND[7] = {
	vec3(0.067, 0.227, 0.431), vec3(0.090, 0.345, 0.557), vec3(0.157, 0.518, 0.667), vec3(0.839, 0.745, 0.518),
	vec3(0.329, 0.549, 0.306), vec3(0.220, 0.424, 0.275), vec3(0.494, 0.439, 0.329)
};

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float layers(vec2 p) {
	float sum = 0.0;
	float share = 0.5;
	for (int i = 0; i < 5; i++) {
		sum += share * value_noise(p);
		p = p * 2.0 + vec2(17.0, 31.0);
		share *= 0.5;
	}
	return sum;
}

void fragment() {
	vec2 at = (UV * 2.0 - 1.0) * AIR;
	float far = length(at);
	vec2 cell = floor(at * PIXELS * 0.5);
	vec2 p = (cell + 0.5) / (PIXELS * 0.5);
	float d = dot(p, p);
	if (d <= 1.0) {
		float z = sqrt(1.0 - d);
		float bulge = 1.0 + 0.55 * (1.0 - z);
		float ground = layers(p * bulge * 3.2 + vec2(9.0, 4.0));
		float cloud = layers(p * bulge * vec2(5.0, 3.6) + vec2(60.0 + ground * 2.0, 20.0));
		float dither = mod(cell.x + cell.y, 2.0) * 0.012;
		float height = ground + dither;
		int index = height < 0.42 ? 0 : height < 0.475 ? 1 : height < 0.5 ? 2 : height < 0.512 ? 3 : height < 0.57 ? 4 : height < 0.63 ? 5 : 6;
		vec3 color = LAND[index];
		if (cloud + dither > 0.6) {
			color = vec3(0.91, 0.94, 0.965);
		} else if (cloud + dither > 0.57) {
			color = (color + 0.843) * 0.5;
		}
		float light = clamp(0.42 + 0.34 * z - p.x * 0.32 - p.y * 0.42, 0.16, 1.1);
		COLOR = vec4(color * round(light * 9.0) / 9.0 + vec3(0.0, 0.0, 0.04), 1.0);
	} else {
		float height = clamp((far - 0.96) / (AIR - 0.96), 0.0, 1.0);
		vec4 near_air = mix(vec4(0.5, 0.88, 1.0, 0.8), vec4(0.34, 0.72, 1.0, 0.53), min(height / 0.22, 1.0));
		COLOR = mix(near_air, vec4(0.23, 0.42, 1.0, 0.0), clamp((height - 0.22) / 0.78, 0.0, 1.0));
	}
}
