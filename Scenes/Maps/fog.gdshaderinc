// How thick the fog of a skirmish is at a point of the screen, in pixels: 0 is clear, 1 is hidden. It thickens little
// by little, and each viewer clears a circle with a soft edge. skirmish.gd has the same formula in _fog_at().

uniform float strength = 1.0;
uniform float start_x; // Where it begins, and where it hides everything.
uniform float thick_x;
uniform float clear_share; // Part of a circle that is completely clear.
uniform vec3 viewers[24]; // Position, then radius.
uniform int viewer_count = 0;

// A random value for each cell. With whole numbers, neighbours agree exactly, so no edge shows between cells.
float hash(vec2 cell) {
	uvec2 n = uvec2(ivec2(cell) + ivec2(32768));
	uint h = (n.x * 374761393u) + (n.y * 668265263u);
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = h ^ (h >> 16u);
	return float(h & 65535u) / 65535.0;
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float fog_at(vec2 at, float time) {
	// Slow clouds make the edges less regular.
	float clouds = (noise((at / 130.0) + vec2(time * 0.05, 0.0)) * 0.65) + (noise((at / 55.0) - vec2(time * 0.04, time * 0.02)) * 0.35) - 0.5;
	float fog = smoothstep(start_x, thick_x, at.x + (clouds * 110.0));
	for (int i = 0; i < viewer_count; i++) {
		float radius = max(viewers[i].z, 1.0);
		fog *= smoothstep(radius * clear_share, radius, distance(at, viewers[i].xy) + (clouds * 60.0));
	}
	return fog * strength;
}
