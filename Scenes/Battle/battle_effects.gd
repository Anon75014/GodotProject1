extends Node2D
# Draws shots (charge, travel, impact), torpedoes and explosions. Never affects combat:
# damage is already decided when fire() is called. shot_landed tells the display
# when to show it. Torpedoes are drawn where the simulation says they are.
#
# Ships are display dictionaries; only "type", "side" and "shown_pos" are read.

signal shot_landed(target: Dictionary, hit: RefCounted)

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const WeaponShape = preload("res://Scenes/Battle/weapon_shape.gd")

const CHARGE_TIME := 0.22
const BEAM_GROW_TIME := 0.04
const BEAM_TIME := 0.22
const ACTIVE_TIME := 0.5
# A Piercing beam: it charges, then fires. Its damage shows when it fires.
const PIERCE_CHARGE := 0.2
const PIERCE_TIME := 0.35
const BULLET_SPEED := 1600.0
const BLAST_TIME := 0.4
const NUMBER_TIME := 0.9
const NUMBER_RISE := 46.0
# Font size of a damage number, from the weakest hit to the strongest.
const NUMBER_SIZES := Vector2(13, 34)
const NUMBER_MAX_DAMAGE := 100.0
const WAVE_TIME := 0.1
const VOLLEY_TIME := 0.35
const VOLLEY_START := 28.0 # From the center of the ship to its side guns.
const IMPACT_TIME := 0.15
const EXPLOSION_FPS := 12.0
const ANIMATION_FPS := 15.0
const BEAM_SCALE := 2.0
const MUZZLE_DISTANCE := 34.0
# Opposing beams in the same column sit side by side instead of overlapping.
const BEAM_SIDE_OFFSET := 8.0

var unit_to_screen: Callable
var shots: Array = []
var impacts: Array = []
var blasts: Array = []
var volleys: Array = []
var numbers: Array = []
var beams: Array = [] # Piercing beams.
var shield_waves: Array = []
var torpedoes: Array = [] # The torpedoes in flight, from the simulation.
var explosions: Array = []
# Keeps textures alive: Godot renders them after _draw() has returned.
var textures: Dictionary = {}


# hit: from the simulation. Its weapon's look is "beam", "wave" or "bullet".
func fire(source: Dictionary, target: Dictionary, hit: RefCounted) -> void:
	var look: String = hit.weapon.look
	shots.append({
		"source": source, "target": target, "look": look, "hit": hit,
		"charge": 0.0 if look == "bullet" else CHARGE_TIME, "elapsed": 0.0, "travel": -1.0, "landed": false
	})
	# One volley covers both sides, however many enemies it hits at that moment.
	if look == "wave" and not volleys.any(func(v): return is_same(v["source"], source) and v["elapsed"] == 0.0):
		volleys.append({"source": source, "shape": hit.weapon.shape, "elapsed": 0.0})


# Torpedo explosion, as wide as its damage area. Position and radius in units.
func blast(at: Vector2, radius: float, side: String) -> void:
	var center: Vector2 = unit_to_screen.call(at)
	var edge: Vector2 = unit_to_screen.call(at + Vector2(radius, 0))
	blasts.append({"at": center, "radius": edge.x - center.x, "color": PrototypeShipData.SHOT_COLORS[side], "elapsed": 0.0})


# A Piercing beam. aim and half_width in units.
func pierce(source: Dictionary, aim: Vector2, half_width: float) -> void:
	var width: float = _screen_pos(source).distance_to(_offset_pos(source, Vector2(half_width * 2.0, 0)))
	beams.append({"source": source, "aim": aim, "width": width, "hits": [], "landed": false, "elapsed": 0.0})


# One of the ships hit by the beam its source has just fired.
func add_pierce_hit(source: Dictionary, target: Dictionary, hit: RefCounted) -> void:
	for beam in beams:
		if is_same(beam["source"], source) and not beam["landed"]:
			beam["hits"].append([target, hit])


# aim: from the ship to the end of the cone. angle: either side, in degrees.
func shield_wave(from: Vector2, aim: Vector2, angle: float) -> void:
	var start: Vector2 = unit_to_screen.call(from)
	shield_waves.append({"from": start, "aim": unit_to_screen.call(from + aim) - start, "angle": deg_to_rad(angle), "elapsed": 0.0})


func break_shield(ship: Dictionary) -> void:
	impacts.append({"at": _screen_pos(ship), "color": PrototypeShipData.SHIELD_COLOR, "size": 2.5, "elapsed": 0.0})


# A damage number that floats up from the ship, blue when the shield took it.
# Close hits on one ship are spread sideways.
func show_damage(ship: Dictionary, damage: float, on_shield: bool) -> void:
	var recent = numbers.filter(func(n): return is_same(n["ship"], ship) and n["elapsed"] < NUMBER_TIME * 0.4)
	var slot = 0
	while recent.any(func(n): return n["slot"] == slot):
		slot += 1
	numbers.append({"ship": ship, "damage": damage, "on_shield": on_shield, "slot": slot, "elapsed": 0.0})


# True while a ship still has a shot to release, so it is not shown exploding before.
# True while something is still to be seen: shots, explosions or damage numbers.
func is_busy() -> bool:
	return [shots, impacts, blasts, volleys, numbers, beams, shield_waves, explosions].any(func(items): return not items.is_empty())


func is_charging(ship: Dictionary) -> bool:
	return shots.any(func(s): return is_same(s["source"], ship) and s["elapsed"] < s["charge"])


func explode(ship: Dictionary) -> void:
	explosions.append({"ship": ship, "at": _screen_pos(ship), "elapsed": 0.0})


func clear() -> void:
	shots.clear()
	impacts.clear()
	blasts.clear()
	volleys.clear()
	numbers.clear()
	beams.clear()
	shield_waves.clear()
	torpedoes = []
	explosions.clear()
	queue_redraw()


func advance(delta: float) -> void:
	for shot in shots:
		shot["elapsed"] += delta
		if shot["travel"] < 0.0 and shot["elapsed"] >= shot["charge"]:
			shot["travel"] = _travel_time(shot)
		if not shot["landed"] and shot["elapsed"] >= shot["charge"] + maxf(shot["travel"], 0.0):
			shot["landed"] = true
			impacts.append({"at": _target_point(shot), "color": _color(shot["source"]), "size": 0.4 if shot["look"] == "bullet" else 1.0, "elapsed": 0.0})
			shot_landed.emit(shot["target"], shot["hit"])
	for beam in beams:
		if not beam["landed"] and beam["elapsed"] >= PIERCE_CHARGE:
			beam["landed"] = true
			for pair in beam["hits"]:
				impacts.append({"at": _screen_pos(pair[0]), "color": _color(beam["source"]), "size": 2.5, "elapsed": 0.0})
				shot_landed.emit(pair[0], pair[1])
	for effect in impacts + blasts + volleys + explosions + numbers + beams + shield_waves:
		effect["elapsed"] += delta

	shots = shots.filter(func(s): return not s["landed"] or (s["look"] == "beam" and s["elapsed"] < s["charge"] + BEAM_TIME))
	impacts = impacts.filter(func(e): return e["elapsed"] < IMPACT_TIME)
	blasts = blasts.filter(func(e): return e["elapsed"] < BLAST_TIME)
	volleys = volleys.filter(func(v): return v["elapsed"] < CHARGE_TIME + VOLLEY_TIME)
	numbers = numbers.filter(func(e): return e["elapsed"] < NUMBER_TIME)
	beams = beams.filter(func(e): return e["elapsed"] < PIERCE_CHARGE + PIERCE_TIME)
	shield_waves = shield_waves.filter(func(e): return e["elapsed"] < ACTIVE_TIME)
	explosions = explosions.filter(func(e): return _explosion_frame(e) < _explosion_frame_count(e))
	queue_redraw()


func _draw() -> void:
	for explosion in explosions:
		_draw_explosion(explosion)
	for item in blasts:
		_draw_blast(item)
	for volley in volleys:
		_draw_volley(volley)
	for beam in beams:
		_draw_pierce(beam)
	for wave in shield_waves:
		var t = wave["elapsed"] / ACTIVE_TIME
		var radius = wave["aim"].length() * (1.0 - pow(1.0 - t, 3.0))
		var middle = wave["aim"].angle()
		draw_arc(wave["from"], radius * 0.5, middle - wave["angle"], middle + wave["angle"], 32, Color(PrototypeShipData.SHIELD_COLOR, 0.25 * (1.0 - t)), radius)
		draw_arc(wave["from"], radius, middle - wave["angle"], middle + wave["angle"], 32, Color(PrototypeShipData.SHIELD_COLOR, 1.0 - t), 5.0)
	for torpedo in torpedoes:
		_draw_torpedo(torpedo)
	for shot in shots:
		if shot["look"] == "wave":
			continue # Drawn once for both sides, by _draw_volley().
		if shot["elapsed"] < shot["charge"]:
			_draw_charge(_source_point(shot), shot["elapsed"] / shot["charge"], _color(shot["source"]))
		else:
			match shot["look"]:
				"beam":
					_draw_beam(shot)
				"bullet":
					_draw_moving_sprite(shot, "bullet", 2.0)
	for impact in impacts:
		var t = impact["elapsed"] / IMPACT_TIME
		draw_circle(impact["at"], lerpf(6.0, 20.0, t) * impact["size"], Color(impact["color"], 0.6 * (1.0 - t)))
		draw_circle(impact["at"], lerpf(8.0, 2.0, t) * impact["size"], Color(1, 1, 1, 1.0 - t))
	for number in numbers:
		_draw_number(number)


# A growing ball of energy on the ship, then a ray as wide as the area it hits.
func _draw_pierce(beam: Dictionary) -> void:
	var from = _screen_pos(beam["source"])
	var end = _offset_pos(beam["source"], beam["aim"])
	var color = _color(beam["source"])
	var width: float = beam["width"]
	if beam["elapsed"] < PIERCE_CHARGE:
		var t = beam["elapsed"] / PIERCE_CHARGE
		draw_line(from, end, Color(color, 0.15 + (0.35 * t)), 2.0)
		for i in range(12):
			var direction = Vector2.from_angle((TAU * i / 12.0) + (t * 3.0))
			draw_circle(from + (direction * 70.0 * (1.0 - fmod(t + (i * 0.23), 1.0))), 3.5, Color(color, 0.4 + (0.6 * t)))
		draw_circle(from, 34.0 * t, Color(color, 0.35))
		draw_circle(from, 22.0 * t, color)
		draw_circle(from, 12.0 * t, Color.WHITE)
		return
	var elapsed = beam["elapsed"] - PIERCE_CHARGE
	var fade = clampf(2.0 * (1.0 - (elapsed / PIERCE_TIME)), 0.0, 1.0) # Full for the first half.
	var to = from.lerp(end, minf(elapsed / BEAM_GROW_TIME, 1.0))
	var pulse = 0.85 + (0.15 * sin(elapsed * 90.0))
	draw_line(from, to, Color(color, 0.3 * fade), width)
	draw_line(from, to, Color(color, 0.85 * fade), width * 0.5 * pulse * fade)
	draw_line(from, to, Color(1, 1, 1, fade), width * 0.25 * pulse * fade)
	draw_circle(from, 26.0 * fade, Color(color, 0.7 * fade))
	draw_circle(from, 14.0 * fade, Color(1, 1, 1, fade))


func _draw_number(number: Dictionary) -> void:
	var t = number["elapsed"] / NUMBER_TIME
	var strength = clampf(number["damage"] / NUMBER_MAX_DAMAGE, 0.0, 1.0)
	var font_size = roundi(lerpf(NUMBER_SIZES.x, NUMBER_SIZES.y, strength))
	# Slots 0, 1, 2, 3... sit at the center, right, left, further right...
	var slot: int = number["slot"]
	var side_step = ceilf(slot / 2.0) * (1.0 if slot % 2 == 1 else -1.0) * 38.0
	var rise = NUMBER_RISE * (1.0 - pow(1.0 - t, 2.0))
	var at = Vector2(side_step - 60.0, -14.0 - rise) # From the ship. Always upright.
	draw_set_transform(_screen_pos(number["ship"]), -global_rotation)
	var alpha = clampf((1.0 - t) * 2.5, 0.0, 1.0)
	var color = Color(1.0, 0.55, 0.5, alpha) if number["ship"]["side"] == "player" else Color(1, 1, 1, alpha)
	if number["on_shield"]:
		color = Color(PrototypeShipData.SHIELD_COLOR, alpha)
	var text = str(roundi(number["damage"]))
	var font = ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 120.0, font_size, 6, Color(0, 0, 0, alpha * 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 120.0, font_size, color)
	draw_set_transform(Vector2.ZERO)


func _draw_blast(item: Dictionary) -> void:
	var t = item["elapsed"] / BLAST_TIME
	var radius = item["radius"] * (1.0 - pow(1.0 - t, 3.0)) # Fast at first, then slows down.
	var fade = 1.0 - t
	draw_circle(item["at"], radius, Color(1.0, 0.5, 0.15, 0.45 * fade))
	draw_circle(item["at"], radius * 0.6, Color(1.0, 0.85, 0.5, 0.6 * fade))
	draw_circle(item["at"], radius * 0.3, Color(1, 1, 1, 0.8 * fade))
	draw_arc(item["at"], radius, 0.0, TAU, 48, Color(item["color"], fade), 3.0)


# Both side arcs light up over the exact area they hit, with a wave crossing each.
func _draw_volley(volley: Dictionary) -> void:
	var source: Dictionary = volley["source"]
	var color = _color(source)
	var at = _screen_pos(source)
	if volley["elapsed"] < CHARGE_TIME:
		for direction in [Vector2.LEFT, Vector2.RIGHT]:
			_draw_charge(at + (direction * VOLLEY_START), volley["elapsed"] / CHARGE_TIME, color)
		return
	var elapsed = volley["elapsed"] - CHARGE_TIME
	var fade = 1.0 - (elapsed / VOLLEY_TIME)
	for outline in WeaponShape.outlines(volley["shape"]):
		var area = PackedVector2Array()
		for point in outline:
			area.append(_offset_pos(source, point))
		draw_colored_polygon(area, Color(color, 0.4 * fade))
		area.append(area[0])
		draw_polyline(area, Color(color, fade), 3.0)
	if elapsed < WAVE_TIME * 1.5:
		var reach = _offset_pos(source, Vector2(WeaponShape.max_side(volley["shape"]), 0)).x - at.x
		for direction in [Vector2.LEFT, Vector2.RIGHT]:
			var distance = lerpf(VOLLEY_START, reach, elapsed / (WAVE_TIME * 1.5))
			_draw_sprite("wave", source["side"], at + (direction * distance), direction, 2.0, elapsed)


func _draw_torpedo(torpedo) -> void:
	var side = "player" if torpedo.source.is_player else "enemy"
	var at: Vector2 = unit_to_screen.call(Vector2(torpedo.x, torpedo.y))
	var to: Vector2 = unit_to_screen.call(Vector2(torpedo.target_x, torpedo.target_y))
	var direction = at.direction_to(to)
	var color: Color = PrototypeShipData.SHOT_COLORS[side]
	if torpedo.is_aimed: # Where it will explode, so that both sides can see it coming.
		var radius = to.distance_to(unit_to_screen.call(Vector2(torpedo.target_x + torpedo.weapon.splash_radius, torpedo.target_y)))
		draw_circle(to, radius, Color(color, 0.12))
		draw_arc(to, radius, 0.0, TAU, 48, Color(color, 0.8), 3.0)
	draw_line(at, at - (direction * 26.0), Color(color, 0.35), 7.0)
	draw_circle(at, 9.0, Color(color, 0.3))
	_draw_sprite("torpedo", side, at, direction, 2.4 if torpedo.is_aimed else 1.4, Time.get_ticks_msec() / 1000.0)


# Sparks converge on a growing ball of energy at the weapon.
func _draw_charge(at: Vector2, t: float, color: Color) -> void:
	for i in range(6):
		var direction = Vector2.from_angle((TAU * i / 6.0) + (t * 2.0))
		draw_circle(at + (direction * 24.0 * (1.0 - t)), 2.0, Color(color, 0.4 + (0.6 * t)))
	draw_circle(at, 13.0 * t, Color(color, 0.35))
	draw_circle(at, 8.0 * t, color)
	draw_circle(at, 4.0 * t, Color.WHITE)


func _draw_beam(shot: Dictionary) -> void:
	var elapsed = shot["elapsed"] - shot["charge"]
	var from = _source_point(shot)
	var to = _target_point(shot)
	var length = from.distance_to(to) * minf(elapsed / BEAM_GROW_TIME, 1.0)
	var alpha = clampf((BEAM_TIME - elapsed) / (BEAM_TIME * 0.5), 0.0, 1.0)
	var color = _color(shot["source"])
	var direction = from.direction_to(to)

	draw_line(from, from + (direction * length), Color(color, 0.25 * alpha), 22.0)
	draw_circle(from, 11.0, Color(color, 0.6 * alpha))

	# The ray art points up: repeat it along the beam rather than stretching it.
	var art: Dictionary = PrototypeShipData.PROJECTILES["ray"][shot["source"]["side"]]
	var texture: Texture2D = _texture(art["texture"])
	var frame_size = Vector2(texture.get_width() / float(art["frames"]), texture.get_height())
	var frame = int(elapsed * ANIMATION_FPS) % int(art["frames"])
	draw_set_transform(from, direction.angle() + (PI * 0.5))
	var drawn = 0.0
	while drawn < length:
		var piece = minf(frame_size.y, (length - drawn) / BEAM_SCALE)
		var piece_px = piece * BEAM_SCALE
		var region = Rect2(frame * frame_size.x, frame_size.y - piece, frame_size.x, piece)
		var width = frame_size.x * BEAM_SCALE
		draw_texture_rect_region(texture, Rect2(-width * 0.5, -drawn - piece_px, width, piece_px), region, Color(1, 1, 1, alpha))
		drawn += piece_px
	draw_set_transform(Vector2.ZERO)


func _draw_moving_sprite(shot: Dictionary, projectile: String, size: float) -> void:
	var elapsed = shot["elapsed"] - shot["charge"]
	var from = _source_point(shot)
	var to = _target_point(shot)
	var at = from.lerp(to, clampf(elapsed / shot["travel"], 0.0, 1.0))
	_draw_sprite(projectile, shot["source"]["side"], at, from.direction_to(to), size, elapsed)


# Projectile art points up.
func _draw_sprite(projectile: String, side: String, at: Vector2, direction: Vector2, size: float, elapsed: float) -> void:
	var art: Dictionary = PrototypeShipData.PROJECTILES[projectile][side]
	var texture: Texture2D = _texture(art["texture"])
	var frame_size = Vector2(texture.get_width() / float(art["frames"]), texture.get_height())
	var frame = int(elapsed * ANIMATION_FPS) % int(art["frames"])
	draw_set_transform(at, direction.angle() + (PI * 0.5), Vector2(size, size))
	draw_texture_rect_region(texture, Rect2(-frame_size * 0.5, frame_size), Rect2(Vector2(frame * frame_size.x, 0), frame_size))
	draw_set_transform(Vector2.ZERO)


func _draw_explosion(explosion: Dictionary) -> void:
	var ship: Dictionary = explosion["ship"]
	var texture: Texture2D = _texture(_animation(ship)["destruction_sheet"])
	var size = float(texture.get_height())
	draw_set_transform(explosion["at"], PI if ship["side"] == "enemy" else 0.0, PrototypeShipData.SHIP_STATS[ship["type"]]["scale"])
	draw_texture_rect_region(texture, Rect2(-size * 0.5, -size * 0.5, size, size), Rect2(_explosion_frame(explosion) * size, 0, size, size))
	draw_set_transform(Vector2.ZERO)


func _explosion_frame(explosion: Dictionary) -> int:
	# The first frames only show the intact ship, so they are skipped.
	return _animation(explosion["ship"])["destruction_start"] + int(explosion["elapsed"] * EXPLOSION_FPS)


func _explosion_frame_count(explosion: Dictionary) -> int:
	var texture: Texture2D = _texture(_animation(explosion["ship"])["destruction_sheet"])
	return int(texture.get_width() / float(texture.get_height()))


func _travel_time(shot: Dictionary) -> float:
	match shot["look"]:
		"beam":
			return BEAM_GROW_TIME
		"bullet":
			return maxf(0.05, _source_point(shot).distance_to(_target_point(shot)) / BULLET_SPEED)
	return WAVE_TIME


func _source_point(shot: Dictionary) -> Vector2:
	var source: Dictionary = shot["source"]
	var at = _screen_pos(source)
	if shot["look"] == "bullet": # Small guns turn towards their target.
		return at + (at.direction_to(_screen_pos(shot["target"])) * MUZZLE_DISTANCE)
	var forward = 1.0 if source["side"] == "enemy" else -1.0
	return at + Vector2(_beam_offset(shot), forward * MUZZLE_DISTANCE)


func _target_point(shot: Dictionary) -> Vector2:
	return _screen_pos(shot["target"]) + Vector2(_beam_offset(shot), 0)


func _beam_offset(shot: Dictionary) -> float:
	if shot["look"] != "beam":
		return 0.0
	return BEAM_SIDE_OFFSET if shot["source"]["side"] == "player" else -BEAM_SIDE_OFFSET


func _screen_pos(ship: Dictionary) -> Vector2:
	return unit_to_screen.call(ship["shown_pos"])


# A point around a ship, in units.
func _offset_pos(ship: Dictionary, offset: Vector2) -> Vector2:
	return unit_to_screen.call(ship["shown_pos"] + offset)


func _color(ship: Dictionary) -> Color:
	return PrototypeShipData.SHOT_COLORS[ship["side"]]


func _animation(ship: Dictionary) -> Dictionary:
	return PrototypeShipData.SHIP_ANIMATIONS[ship["type"]][ship["side"]]


func _texture(path: String) -> Texture2D:
	if not textures.has(path):
		textures[path] = load(path)
	return textures[path]
