shader_type canvas_item;
// Night over the unexplored part of the ring, on a square around the planet. The planet itself stays clear.

uniform float darkness[8]; // For each territory, clockwise. The first one is centered on first_angle.
uniform float first_angle = -22.5;
uniform vec4 color : source_color = vec4(0.047, 0.031, 0.102, 1.0);
uniform float half_size = 9000.0; // Of the square, in units.
uniform float planet_radius = 1040.0;

void fragment() {
	vec2 at = (UV * 2.0 - 1.0) * half_size;
	float angle = degrees(atan(at.x, -at.y));
	float place = mod((angle - first_angle) / 45.0, 8.0);
	int left = int(floor(place)) % 8;
	// Each territory has its own darkness. The change happens on the darker side of the border.
	float before = darkness[left];
	float after = darkness[(left + 1) % 8];
	float shift = before < after ? 0.0 : -0.3;
	float dark = mix(before, after, smoothstep(0.5 + shift, 0.8 + shift, fract(place)));
	COLOR = vec4(color.rgb, dark * step(planet_radius, length(at)));
}
