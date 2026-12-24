shader_type canvas_item;
// Night over the part of the map that the player does not see. The background and the enemy base stay visible.

#include "res://Scenes/Maps/fog.gdshaderinc"

uniform vec4 night_color : source_color; // Its alpha is how dark the night is.

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	COLOR = vec4(night_color.rgb, night_color.a * fog_at(at, TIME));
}
