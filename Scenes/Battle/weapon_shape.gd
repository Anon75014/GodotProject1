extends RefCounted
# The area a weapon covers. Combat, simulations and the range display all use this file,
# so the player always sees exactly what can be hit.
#
# "side" is how far sideways an enemy is, center to center (never negative: shapes are symmetrical).
# "ahead" is how far in front of the ship it is, negative once passed.
# Ships never move sideways, so an enemy crosses a shape in a single stretch of "ahead".
#
# Shapes, as written in the ship data:
#   line        a strip ahead:                       half_width, range
#   cone        a circle arc ahead:                  angle (either side of straight ahead), range
#   side_rear   the rest of the circle:              angle (left uncovered ahead), range
#   circle      a circle touching the ship's nose:   radius
#   broadside   an arc on each side of the ship:     angle (either side of sideways), range,
#                                                    gap (nothing closer sideways than this is hit)

const NOTHING := Vector2(1.0, -1.0)
const OUTLINE_STEPS := 24


# Where an enemy at this sideways distance is covered: x is the lowest "ahead", y the highest.
# x > y (see NOTHING) when it never is.
static func span(shape: Dictionary, side: float) -> Vector2:
	if side > max_side(shape):
		return NOTHING
	match shape["type"]:
		"line":
			return Vector2(0.0, shape["range"])
		"cone":
			return Vector2(side / tan(deg_to_rad(shape["angle"])), _chord(shape["range"], side))
		"side_rear":
			var chord := _chord(shape["range"], side)
			return Vector2(-chord, minf(chord, side / tan(deg_to_rad(shape["angle"]))))
		"circle":
			var half := _chord(shape["radius"], side)
			return Vector2(shape["radius"] - half, shape["radius"] + half)
		"broadside":
			if side <= shape["gap"]:
				return NOTHING
			var half := minf(_chord(shape["range"], side), side * tan(deg_to_rad(shape["angle"])))
			return Vector2(-half, half)
	push_error("Unknown weapon shape: %s" % shape["type"])
	return NOTHING


static func covers(shape: Dictionary, side: float) -> bool:
	var stretch := span(shape, side)
	return stretch.x < stretch.y # An enemy that only touches the edge is never hit.


static func max_side(shape: Dictionary) -> float:
	match shape["type"]:
		"line":
			return shape["half_width"]
		"cone":
			return shape["range"] * sin(deg_to_rad(shape["angle"]))
		"circle":
			return shape["radius"]
	return shape["range"]


# How far behind the ship the shape goes at most.
static func max_behind(shape: Dictionary) -> float:
	match shape["type"]:
		"side_rear":
			return shape["range"]
		"broadside":
			return shape["range"] * sin(deg_to_rad(shape["angle"]))
	return 0.0


# Polygons to draw, around a ship at (0, 0) facing up (negative y), in units.
static func outlines(shape: Dictionary) -> Array[PackedVector2Array]:
	if shape["type"] == "broadside":
		return [_outline(shape, 1.0, false), _outline(shape, -1.0, false)]
	return [_outline(shape, 1.0, true)]


static func _outline(shape: Dictionary, direction: float, both_sides: bool) -> PackedVector2Array:
	# Just past the gap, where the shape starts.
	var inner: float = shape.get("gap", 0.0) + (0.01 if shape.has("gap") else 0.0)
	var outer := max_side(shape)
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in range(-OUTLINE_STEPS if both_sides else 0, OUTLINE_STEPS + 1):
		# Points get closer together near the edge, where circles curve the most.
		var x := signf(i) * lerpf(inner, outer, sin(absf(i) / OUTLINE_STEPS * PI * 0.5)) if i != 0 else inner
		var stretch := span(shape, minf(absf(x), outer))
		top.append(Vector2(x * direction, -stretch.y))
		bottom.append(Vector2(x * direction, -stretch.x))
	bottom.reverse()

	var outline := PackedVector2Array()
	for point in top + bottom:
		if outline.is_empty() or not point.is_equal_approx(outline[-1]):
			outline.append(point)
	if outline[0].is_equal_approx(outline[-1]):
		outline.remove_at(outline.size() - 1)
	return outline


# Half the height of a circle at this sideways distance from its center.
static func _chord(radius: float, side: float) -> float:
	return sqrt(maxf(0.0, (radius * radius) - (side * side)))
