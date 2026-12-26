shader_type canvas_item;
// The rocks of the natural ring. A rock never gets smaller than about one pixel, whatever the zoom.

uniform float smallest = 2.0; // Radius, in units.

void vertex() {
	VERTEX *= max(1.0, smallest / INSTANCE_CUSTOM.x);
}
