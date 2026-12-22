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


static func is_far_enough(place: Vector2, other_places: Array) -> bool:
	return other_places.all(func(other): return place.distance_to(other) >= MIN_SPACING)
