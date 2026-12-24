shader_type canvas_item;
render_mode unshaded;
// Hides ships, shots and explosions in the fog. For a CanvasGroup that contains them.

#include "res://Scenes/Maps/fog.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec4 units = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (units.a > 0.0001) {
		units.rgb /= units.a;
	}
	COLOR = vec4(units.rgb, units.a * (1.0 - fog_at(at, TIME)));
}
