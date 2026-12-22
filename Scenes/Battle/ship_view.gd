extends Node2D
# Displays one ship: hull, animated weapon and HP arc. Never affects combat.

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")

# The HP arc curves around the back of the ship.
const HP_ARC_ANGLE := deg_to_rad(100.0)
const HP_ARC_WIDTH := 5.0
const RELEASE_TIME := 0.2

var weapon_sprite: Sprite2D
var max_hp := 0.0
var arc_radius := 0.0
var hp_ratio := 1.0
var is_enemy := false
var is_selected := false # Shows the HP even when undamaged, with its value.
var anim: Dictionary
var charge_time := 0.0
var fire_elapsed := -1.0 # Negative when the weapon is idle.
var shots_fired := 0


func setup(ship_type: String, side: String) -> void:
	var stats: Dictionary = PrototypeShipData.SHIP_STATS[ship_type]
	max_hp = stats["hp"]
	arc_radius = stats["hp_arc_radius"]
	is_enemy = side == "enemy"
	anim = PrototypeShipData.SHIP_ANIMATIONS[ship_type][side]

	var hull = Sprite2D.new()
	hull.texture = load(stats["%s_texture" % side])
	weapon_sprite = Sprite2D.new()
	weapon_sprite.texture = load(anim["weapon_sheet"])
	# Frames are square, laid out in one row.
	weapon_sprite.hframes = int(weapon_sprite.texture.get_width() / float(weapon_sprite.texture.get_height()))
	for sprite in [hull, weapon_sprite]:
		sprite.scale = stats["scale"]
		sprite.modulate = stats["tint"]
		sprite.rotation = PI if side == "enemy" else 0.0
		add_child(sprite)


func set_hp_ratio(ratio: float) -> void:
	hp_ratio = clampf(ratio, 0.0, 1.0)
	queue_redraw()


func set_selected(selected: bool) -> void:
	is_selected = selected
	queue_redraw()


# Drawn before the child sprites, so the arc stays behind the ship.
func _draw() -> void:
	if hp_ratio >= 1.0 and not is_selected:
		return
	var back = -PI * 0.5 if is_enemy else PI * 0.5
	var left = back - (HP_ARC_ANGLE * 0.5) if is_enemy else back + (HP_ARC_ANGLE * 0.5)
	var sweep = HP_ARC_ANGLE if is_enemy else -HP_ARC_ANGLE
	draw_arc(Vector2.ZERO, arc_radius, left, left + sweep, 24, Color(0.03, 0.03, 0.05, 0.85), HP_ARC_WIDTH + 3.0, true)
	if hp_ratio > 0.0:
		# Green when healthy, then yellow, then red.
		var color = Color.from_hsv(0.36 * hp_ratio, 0.8, 1.0)
		draw_arc(Vector2.ZERO, arc_radius, left, left + (sweep * hp_ratio), 24, color, HP_ARC_WIDTH, true)
	if is_selected:
		var font = ThemeDB.fallback_font
		var at = Vector2(-50.0, -arc_radius - 2.0) # In front of the ship, clear of the tray.
		draw_string_outline(font, at, "%d HP" % roundi(max_hp * hp_ratio), HORIZONTAL_ALIGNMENT_CENTER, 100.0, 15, 5, Color(0, 0, 0, 0.9))
		draw_string(font, at, "%d HP" % roundi(max_hp * hp_ratio), HORIZONTAL_ALIGNMENT_CENTER, 100.0, 15)


# Plays the charge frames for `duration` seconds, then the release frames.
func play_fire(duration: float) -> void:
	charge_time = duration
	fire_elapsed = 0.0
	shots_fired += 1


func _process(delta: float) -> void:
	if fire_elapsed < 0.0:
		return
	fire_elapsed += delta

	if anim.has("launch_frames"):
		# Torpedo racks: each shot empties one tube.
		var launches: Array = anim["launch_frames"]
		var launch_frame: int = launches[mini(shots_fired, launches.size()) - 1]
		if fire_elapsed < charge_time * 0.5:
			weapon_sprite.frame = launch_frame - 1
		elif fire_elapsed < charge_time:
			weapon_sprite.frame = launch_frame
		else:
			weapon_sprite.frame = launch_frame + 1
			fire_elapsed = -1.0
	elif fire_elapsed < charge_time:
		weapon_sprite.frame = _frame_at(anim["charge"], fire_elapsed / charge_time)
	elif fire_elapsed < charge_time + RELEASE_TIME:
		weapon_sprite.frame = _frame_at(anim["release"], (fire_elapsed - charge_time) / RELEASE_TIME)
	else:
		weapon_sprite.frame = 0
		fire_elapsed = -1.0


func _frame_at(frames: Array, t: float) -> int:
	return mini(frames[0] + int(t * (frames[1] - frames[0] + 1)), frames[1])
