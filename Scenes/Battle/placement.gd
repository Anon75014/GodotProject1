extends RefCounted
# Where the player may put ships. Shared by the game and the simulations.
#
# A place is a Vector2: units from the left edge, then units behind the player front line.

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")

const ZONE_DEPTH := 220.0
const EDGE_MARGIN := 50.0
const SNAP := 25.0
const MIN_SPACING := 100.0


# Nearest allowed step inside the zone.
static func snap(place: Vector2) -> Vector2:
	return Vector2(
		clampf(snappedf(place.x, SNAP), EDGE_MARGIN, CombatSim.FIELD_WIDTH - EDGE_MARGIN),
		clampf(snappedf(place.y, SNAP), 0.0, ZONE_DEPTH)
	)


# Where a new ship goes by itself: the middle of the zone, or the closest free place. First in front, then
# behind in the same row, then the rows on either side. Null when nothing is free.
# Turrets use it too, with their own zone: front and back are the limits of the depth.
static func find_free(other_places: Array, front := 0.0, back := ZONE_DEPTH):
	var middle = Vector2(CombatSim.FIELD_WIDTH * 0.5, snappedf((front + back) * 0.5, SNAP))
	var depths = [middle.y]
	for depth in range(int(middle.y - SNAP), int(front) - 1, -int(SNAP)):
		depths.append(float(depth))
	for depth in range(int(middle.y + SNAP), int(back) + 1, int(SNAP)):
		depths.append(float(depth))
	for offset in range(0, int(middle.x - EDGE_MARGIN) + 1, int(SNAP)):
		for x in ([middle.x] if offset == 0 else [middle.x - offset, middle.x + offset]):
			for depth in depths:
				if is_far_enough(Vector2(x, depth), other_places):
					return Vector2(x, depth)
	return null


static func is_far_enough(place: Vector2, other_places: Array) -> bool:
	return other_places.all(func(other): return place.distance_to(other) >= MIN_SPACING)
