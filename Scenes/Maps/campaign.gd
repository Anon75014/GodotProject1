extends Node2D
# Campaign test: the map of the ring. It displays CampaignMap, and does not decide any rule.
#
# From back to front: the world (map_world.gd, at a low resolution), stations and labels, then the panel and buttons.
# The player first chooses a faction, over the whole ring without fog. Then
# they attack from the map: the skirmish screen opens over this one, which waits, and reports its result. See docs/CAMPAIGN.md.

const CampaignMap = preload("res://Scenes/Campaign/campaign_map.gd")
const MapWorld = preload("res://Scenes/Campaign/map_world.gd")
const SkirmishMatch = preload("res://Scenes/Battle/skirmish_match.gd")
const SKIRMISH_SCENE := preload("res://Scenes/Maps/Skirmish.tscn")
const Sight = CampaignMap.Sight

const SCREEN_SIZE := Vector2(1920, 1080)

# Stations are pictures around the ring. "size" is in units, "smallest" in pixels.
const TERRITORY_STATION := {"radius": 1510.0, "size": 450.0, "smallest": 74.0}
# "territory" is the one that must be seen to know the station. Those with "main_of" are the main building of a faction.
const OTHER_STATIONS := [
	{"name": "Orbital command", "station": "orbital_command_station", "angle": 0.0, "radius": 1510.0, "size": 470.0, "smallest": 66.0, "territory": 0, "main_of": "Junta"},
	{"name": "Communications relay", "station": "communications_relay_station", "angle": 180.0, "radius": 1510.0, "size": 470.0, "smallest": 66.0, "territory": 4, "main_of": "Baraza"},
	{"name": "Cargo trading", "station": "cargo_trading_station", "angle": -11.0, "radius": 1790.0, "size": 270.0, "smallest": 40.0, "territory": 0},
	{"name": "Nuclear power", "station": "nuclear_power_station", "angle": 79.0, "radius": 1790.0, "size": 270.0, "smallest": 40.0, "territory": 2},
	{"name": "Research science", "station": "research_science_station", "angle": -79.0, "radius": 1290.0, "size": 270.0, "smallest": 40.0, "territory": 7},
	{"name": "Planetary defence platform", "station": "planetary_defence_platform", "angle": 135.0, "radius": 1510.0, "size": 400.0, "smallest": 40.0, "territory": 4},
	{"name": "Old colony ship", "station": "massive_circular_ring_station", "angle": 35.0, "radius": 1930.0, "size": 430.0, "smallest": 40.0, "territory": 1},
	{"name": "Deep space outpost", "station": "deep_space_outpost", "angle": -29.0, "radius": 2230.0, "size": 290.0, "smallest": 40.0, "territory": 0},
	{"name": "Abandoned station", "station": "abandoned_space_station", "angle": 5.0, "radius": 2190.0, "size": 310.0, "smallest": 40.0, "territory": 1}
]
# Most pictures are not in Git, because of their licence. A missing one is replaced by a hull with the station's initial.
const STATION_FOLDER := "res://Assets/Bases/"
const SAME_PICTURE := {"orbital_command_station": "Base_1"} # Base_1 is in Git.
const SHADOW_TINT := Color(0.36, 0.29, 0.52) # Of a station under the fog.

const AREA := Vector2(1232.0, 1790.0) # From and to: the part of the ring that belongs to a territory.
const CLICK_AREA := Vector2(1200.0, 1850.0)
const ZOOM_LIMITS := Vector2(0.15, 1.5) # Screen pixels per unit.
const ARC_ZOOM := 0.61 # At most, when showing the player's arc.
const FAR_ZOOM := 0.25 # Below this, only the names of territories are shown.
const WHOLE_RING := 2880.0 # Half of the height to show.
const VIEW_MARGIN := 125.0
const CAMERA_LIMIT := 2700.0 # From the center of the planet.
const ZOOM_STEP := 1.35
const WHEEL_STEP := 1.16
const CAMERA_SPEED := 5.3 # When a button moves the view.
const DASH := 11.0 # Around the selected territory, in pixels.
const CLICK_DISTANCE := 6.0 # In pixels. Beyond it, a press moves the map.

const PANEL_SIZE := Vector2(400, 160)
const ATTACK_WIDTH := 260.0 # Added to the panel when a territory can be attacked.
const PANEL_RIGHT := 1190.0 # At most: buttons are beside it when it is at the top.
const ARROW_RADIUS := 1510.0
const ARROW_CLICK := 34.0 # In pixels.
const PANEL_TOP := 14.0
const PANEL_BOTTOM := 906.0
const CARD_SIZE := Vector2(340, 440)
const CARD_LEFTS := [50.0, 1530.0] # On each side of the ring.
const CARD_TOP := 320.0

const INK := Color("f3eefc")
const SOFT := Color("b9aed0")
const PANE := Color("1c1530ee")
const LINE := Color("4a3d6b")

var map: CampaignMap
var world: MapWorld
var stations := [] # {"name", "station", "at", "size", "smallest", "territory", "is_territory", "main_of"}
var textures := {}
var selected := {} # A station. Empty while choosing a faction.

var camera := Vector2.ZERO
var zoom := 0.5
var goal := {} # {"camera", "zoom"}, while the view moves by itself.
var press := {} # {"start", "moved"}, while the mouse button is held on the map.

var station_layer: Node2D
var choice_nodes: Array[Control] = [] # Shown while choosing a faction.
var map_nodes: Array[Control] = [] # Shown after that.
var panel: Panel
var attack_buttons: Array[Button] = [] # One for each territory from which the player can attack.
var attack_origins: Array = []
var skirmish: Node = null
var arc_button: Button
var ring_button: Button
var fog_button: Button
var name_label: Label
var owner_chip: ColorRect
var owner_label: Label
var detail_label: Label


func _ready() -> void:
	map = CampaignMap.new()
	_build_stations()

	world = MapWorld.new()
	add_child(world)
	var middle_track = stations.filter(func(station): return station["radius"] == 1510.0)
	world.setup(map, SCREEN_SIZE, middle_track.map(func(station): return station["angle"]))
	var picture = TextureRect.new()
	picture.texture = world.get_texture()
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.size = Vector2(world.size) * MapWorld.PIXEL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)

	station_layer = Node2D.new()
	station_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	station_layer.draw.connect(_draw_stations)
	add_child(station_layer)

	_build_ui()
	_build_choice()
	world.fog_enabled = false
	world.refresh()
	for node in map_nodes:
		node.visible = false
	var ring = _ring_view()
	_set_camera(ring["camera"], ring["zoom"])


func _is_choosing() -> bool:
	return map.player_faction == ""


# The part of the ring held by the faction becomes the player's. The fog covers the rest.
func _choose(faction: String) -> void:
	map.player_faction = faction
	for node in choice_nodes:
		node.visible = false
	for node in map_nodes:
		node.visible = true
	world.fog_enabled = true
	world.refresh()
	_select(stations.filter(func(station): return station["is_territory"] and _is_own(station))[0])
	_show_arc()


func _build_stations() -> void:
	for territory in map.territories:
		stations.append(TERRITORY_STATION.merged({
			"name": territory.name, "station": territory.station, "angle": territory.angle, "territory": territory.id, "is_territory": true
		}))
	for data in OTHER_STATIONS:
		stations.append(data.merged({"is_territory": false}))
	for station in stations:
		station["at"] = MapWorld.to_point(station["radius"], station["angle"])
		if not textures.has(station["station"]):
			textures[station["station"]] = _load_picture(station["station"])
	stations.sort_custom(func(a, b): return a["at"].y < b["at"].y) # The lower ones are in front.


# Null if the picture is missing. The pictures are much larger than on screen, so they need smaller versions.
func _load_picture(station: String) -> Texture2D:
	for file in [station, SAME_PICTURE.get(station, "")]:
		var path = STATION_FOLDER + file + ".png"
		if file != "" and ResourceLoader.exists(path):
			var image: Image = load(path).get_image()
			image.generate_mipmaps()
			return ImageTexture.create_from_image(image)
	return null


# --- Buttons and panel ---

func _build_ui() -> void:
	var title = _add_pane(Rect2(16, 14, 300, 58))
	_add_label(title, Rect2(16, 0, 280, 58), 30, INK).text = "Campaign"
	arc_button = _add_button(Rect2(1204, 14, 150, 48), "Your arc", _show_arc)
	ring_button = _add_button(Rect2(1362, 14, 160, 48), "Whole ring", _show_ring)
	fog_button = _add_button(Rect2(1530, 14, 170, 48), "Fog of war", _toggle_fog)
	_add_button(Rect2(1744, 14, 160, 48), "Main menu", _go_to_menu)
	var zoom_in = _add_button(Rect2(1852, 960, 52, 48), "+", _zoom_by.bind(ZOOM_STEP, SCREEN_SIZE * 0.5))
	var zoom_out = _add_button(Rect2(1852, 1016, 52, 48), "-", _zoom_by.bind(1.0 / ZOOM_STEP, SCREEN_SIZE * 0.5))

	panel = _add_pane(Rect2(Vector2.ZERO, PANEL_SIZE))
	for i in range(2):
		var button = _add_button(Rect2(PANEL_SIZE.x, 18.0 + (i * 64.0), ATTACK_WIDTH - 18.0, 56), "", _attack_from.bind(i))
		button.reparent(panel, false)
		attack_buttons.append(button)
	map_nodes = [arc_button, ring_button, fog_button, zoom_in, zoom_out, panel]
	name_label = _add_label(panel, Rect2(18, 10, 364, 38), 28, INK)
	owner_chip = ColorRect.new()
	owner_chip.position = Vector2(18, 58)
	owner_chip.size = Vector2(16, 16)
	owner_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(owner_chip)
	owner_label = _add_label(panel, Rect2(44, 52, 338, 28), 19, INK)
	detail_label = _add_label(panel, Rect2(18, 86, 364, 70), 18, SOFT)
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP


# One card for each faction: its main building, its name and its language. The whole card is a button.
func _build_choice() -> void:
	var title = _add_pane(Rect2(660, 14, 600, 58))
	var text = _add_label(title, Rect2(0, 0, 600, 58), 28, INK)
	text.text = "Choose your faction"
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	choice_nodes = [title]
	for faction in CampaignMap.FACTIONS:
		var data = CampaignMap.FACTIONS[faction]
		var card = _add_button(Rect2(Vector2(CARD_LEFTS[choice_nodes.size() - 1], CARD_TOP), CARD_SIZE), "", _choose.bind(faction))
		card.add_theme_stylebox_override("normal", _style(PANE, data["color"]))
		card.add_theme_stylebox_override("hover", _style(Color("332752"), INK))
		choice_nodes.append(card)
		var station = stations.filter(func(other): return other.get("main_of", "") == faction)[0]
		var picture = TextureRect.new()
		picture.position = Vector2(50, 20)
		picture.size = Vector2(240, 240)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.texture = textures[station["station"]]
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(picture)
		if picture.texture == null: # As on the map, a missing picture becomes an initial.
			_add_label(card, Rect2(0, 20, CARD_SIZE.x, 240), 120, INK).text = station["name"][0]
		_add_label(card, Rect2(0, 270, CARD_SIZE.x, 50), 36, data["color"]).text = faction
		_add_label(card, Rect2(0, 324, CARD_SIZE.x, 30), 19, INK).text = "%s-speaking councils" % data["language"]
		_add_label(card, Rect2(0, 360, CARD_SIZE.x, 30), 19, SOFT).text = "Holds %d territories" % map.held_by(faction).size()
		for label in card.get_children().filter(func(child): return child is Label):
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _style(color: Color, border: Color) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(2)
	return style


func _add_pane(rect: Rect2) -> Panel:
	var pane = Panel.new()
	pane.position = rect.position
	pane.size = rect.size
	pane.add_theme_stylebox_override("panel", _style(PANE, LINE))
	add_child(pane)
	return pane


func _add_label(parent: Node, rect: Rect2, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.position = rect.position
	label.size = rect.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _add_button(rect: Rect2, text: String, action: Callable) -> Button:
	var button = Button.new()
	button.position = rect.position
	button.size = rect.size
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_stylebox_override("normal", _style(PANE, LINE))
	button.add_theme_stylebox_override("hover", _style(Color("332752"), LINE))
	button.add_theme_stylebox_override("pressed", _style(Color("332752"), INK))
	button.pressed.connect(action)
	add_child(button)
	return button


# A white border shows that a view or the fog is on.
func _mark(button: Button, is_on: bool) -> void:
	button.add_theme_stylebox_override("normal", _style(PANE, INK if is_on else LINE))


func _toggle_fog() -> void:
	world.fog_enabled = not world.fog_enabled
	world.refresh()
	_select(selected)


func _go_to_menu() -> void:
	get_tree().change_scene_to_file("res://Scenes/Menus/start_screen.tscn")


func _is_own(station: Dictionary) -> bool:
	return map.sight(map.territories[station["territory"]]) == Sight.OWN


func _is_seen(station: Dictionary) -> bool:
	return not world.fog_enabled or map.sight(map.territories[station["territory"]]) != Sight.HIDDEN


func _select(station: Dictionary) -> void:
	selected = station
	var territory = map.territories[station["territory"]]
	var is_seen = _is_seen(station)
	var faction: String = territory.owner if station["is_territory"] else station.get("main_of", "")
	if not is_seen:
		name_label.text = "Unexplored territory" if station["is_territory"] else "Unknown station"
		owner_label.text = "Owner unknown"
		owner_chip.color = MapWorld.HIDDEN_COLOR
	else:
		name_label.text = station["name"]
		owner_label.text = "Nobody" if faction == "" else faction + (" (you)" if faction == map.player_faction else "")
		owner_chip.color = INK if faction == "" else CampaignMap.FACTIONS[faction]["color"]
	if station["is_territory"]:
		var text = "Borders %s." % " and ".join(map.neighbors_of(territory).map(_describe))
		detail_label.text = text
	elif not is_seen:
		detail_label.text = "Take a territory next to it to see what is here."
	elif faction != "":
		detail_label.text = "The main building of %s." % faction
	else:
		detail_label.text = "Only scenery for now."
	_mark(fog_button, world.fog_enabled)
	attack_origins = map.attack_origins(territory) if station["is_territory"] else []
	for i in range(attack_buttons.size()):
		attack_buttons[i].visible = i < attack_origins.size()
		if i < attack_origins.size():
			attack_buttons[i].text = "Attack from %s" % attack_origins[i].name
	_place_panel()
	station_layer.queue_redraw()


# Over the planet, on the side away from the player's arc: it hides no territory of theirs.
func _place_panel() -> void:
	panel.size = PANEL_SIZE + Vector2(0.0 if attack_origins.is_empty() else ATTACK_WIDTH, 0.0)
	var is_top = not map.held_by(map.player_faction).is_empty() and _arc_view()["camera"].y > 0.0
	var left = (SCREEN_SIZE.x - panel.size.x) * 0.5
	panel.position = Vector2(minf(left, PANEL_RIGHT - panel.size.x) if is_top else left, PANEL_TOP if is_top else PANEL_BOTTOM)


# --- Attacks ---

func _attack_from(index: int) -> void:
	var from: CampaignMap.Territory = attack_origins[index]
	var target = map.territories[selected["territory"]]
	skirmish = SKIRMISH_SCENE.instantiate()
	skirmish.campaign = {
		"stations": {"player": from.station, "enemy": target.station},
		"opponent": CampaignMap.OPPONENT,
		"title": "%s's %s" % [target.owner, target.name],
		"outcomes": {
			SkirmishMatch.Result.PLAYER: "You take %s's %s." % [target.owner, target.name],
			SkirmishMatch.Result.ENEMY: "%s takes your %s." % [target.owner, from.name],
			SkirmishMatch.Result.DRAW: "No territory changes hands."
		}
	}
	skirmish.left.connect(_on_skirmish_left.bind(from, target))
	_set_waiting(true)
	get_tree().root.add_child(skirmish)


# During a skirmish, the map is hidden and stands still.
func _set_waiting(is_waiting: bool) -> void:
	visible = not is_waiting
	process_mode = PROCESS_MODE_DISABLED if is_waiting else PROCESS_MODE_INHERIT
	world.render_target_update_mode = SubViewport.UPDATE_DISABLED if is_waiting else SubViewport.UPDATE_ALWAYS


func _on_skirmish_left(result: SkirmishMatch.Result, from: CampaignMap.Territory, target: CampaignMap.Territory) -> void:
	skirmish.queue_free()
	skirmish = null
	press = {}
	var winners = {SkirmishMatch.Result.PLAYER: map.player_faction, SkirmishMatch.Result.ENEMY: target.owner}
	map.finish_attack(from, target, winners.get(result, ""))
	_set_waiting(false)
	world.refresh()
	_select(selected)
	if map.is_over():
		_show_end()
	elif result != SkirmishMatch.Result.NONE:
		_show_arc()


func _show_end() -> void:
	for node in map_nodes:
		node.visible = false
	world.fog_enabled = false
	world.refresh()
	selected = {}
	_show_ring()
	var pane = _add_pane(Rect2(660, 420, 600, 240))
	var has_won = map.territories[0].owner == map.player_faction
	var title = _add_label(pane, Rect2(0, 24, 600, 50), 36, INK)
	title.text = "The whole ring is yours" if has_won else "You have lost your last territory"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var button = _add_button(Rect2(180, 130, 240, 64), "New campaign", func(): get_tree().reload_current_scene())
	button.reparent(pane, false)


func _describe(territory: CampaignMap.Territory) -> String:
	if world.fog_enabled and map.sight(territory) == Sight.HIDDEN:
		return "an unexplored territory"
	return ("your " if territory.owner == map.player_faction else territory.owner + "'s ") + territory.name


# --- View ---

func _to_screen(point: Vector2) -> Vector2:
	return ((point - camera) * zoom) + (SCREEN_SIZE * 0.5)


func _to_world(point: Vector2) -> Vector2:
	return ((point - (SCREEN_SIZE * 0.5)) / zoom) + camera


# The part of the ring that the player holds, wherever it is.
func _arc_view() -> Dictionary:
	var rect := Rect2()
	for territory in map.held_by(map.player_faction):
		for point in _area_outline(territory.angle):
			rect = Rect2(point, Vector2.ZERO) if rect.size == Vector2.ZERO and rect.position == Vector2.ZERO else rect.expand(point)
	rect = rect.grow(VIEW_MARGIN)
	return {"camera": rect.get_center(), "zoom": minf(ARC_ZOOM, minf(SCREEN_SIZE.x / rect.size.x, SCREEN_SIZE.y / rect.size.y))}


func _show_arc() -> void:
	goal = _arc_view()
	_mark_views(true, false)


func _ring_view() -> Dictionary:
	return {"camera": Vector2.ZERO, "zoom": SCREEN_SIZE.y * 0.5 / WHOLE_RING}


func _show_ring() -> void:
	goal = _ring_view()
	_mark_views(false, true)


func _mark_views(arc: bool, ring: bool) -> void:
	_mark(arc_button, arc)
	_mark(ring_button, ring)


func _set_camera(at: Vector2, new_zoom: float) -> void:
	camera = at.limit_length(CAMERA_LIMIT)
	zoom = clampf(new_zoom, ZOOM_LIMITS.x, ZOOM_LIMITS.y)
	world.set_camera(camera, zoom)
	station_layer.queue_redraw()


# The point under "center" stays in place.
func _zoom_by(factor: float, center: Vector2) -> void:
	goal = {}
	_mark_views(false, false)
	var point = _to_world(center)
	var new_zoom = clampf(zoom * factor, ZOOM_LIMITS.x, ZOOM_LIMITS.y)
	_set_camera(point - ((center - (SCREEN_SIZE * 0.5)) / new_zoom), new_zoom)


func _process(delta: float) -> void:
	world.advance(delta)
	if goal.is_empty():
		return
	var share = 1.0 - exp(-delta * CAMERA_SPEED)
	var new_zoom = zoom * pow(goal["zoom"] / zoom, share)
	var at = camera.lerp(goal["camera"], share)
	if absf((goal["zoom"] / new_zoom) - 1.0) < 0.002 and at.distance_to(goal["camera"]) * new_zoom < 0.4:
		at = goal["camera"]
		new_zoom = goal["zoom"]
		goal = {}
	_set_camera(at, new_zoom)


func _unhandled_input(event: InputEvent) -> void:
	if _is_choosing() or map.is_over():
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				press = {"start": event.position, "moved": false}
			else:
				if not press.is_empty() and not press["moved"]:
					_click(event.position)
				press = {}
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom_by(WHEEL_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / WHEEL_STEP, event.position)
	elif event is InputEventMouseMotion and not press.is_empty():
		var offset: Vector2 = event.relative
		if not press["moved"]:
			offset = event.position - press["start"]
			if offset.length() <= CLICK_DISTANCE:
				return
			press["moved"] = true
			goal = {}
			_mark_views(false, false)
		_set_camera(camera - (offset / zoom), zoom)


# An arrow first, then a station, then the territory under the mouse.
func _click(point: Vector2) -> void:
	for arrow in _border_arrows():
		if _to_screen(arrow["at"]).distance_to(point) < ARROW_CLICK:
			var target = stations.filter(func(station): return station["is_territory"] and station["territory"] == arrow["target"])[0]
			_select(target)
			goal = {"camera": target["at"], "zoom": zoom}
			_mark_views(false, false)
			return
	for i in range(stations.size() - 1, -1, -1):
		if _to_screen(stations[i]["at"]).distance_to(point) < maxf(20.0, _station_size(stations[i]) * 0.42):
			_select(stations[i])
			return
	var at = _to_world(point)
	if at.length() < CLICK_AREA.x or at.length() > CLICK_AREA.y:
		return
	var angle = atan2(at.x, -at.y)
	for station in stations:
		if station["is_territory"] and absf(angle_difference(deg_to_rad(station["angle"]), angle)) <= deg_to_rad(MapWorld.TERRITORY_ANGLE * 0.5):
			_select(station)
			return


# --- Drawing ---

func _station_size(station: Dictionary) -> float:
	return maxf(station["size"] * zoom, station["smallest"])


func _area_outline(angle: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var half = MapWorld.TERRITORY_ANGLE * 0.5
	for i in range(31):
		points.append(MapWorld.to_point(AREA.y, angle - half + (i * half / 15.0)))
	for i in range(31):
		points.append(MapWorld.to_point(AREA.x, angle + half - (i * half / 15.0)))
	points.append(points[0])
	return points


func _draw_stations() -> void:
	_draw_selection()
	for station in stations:
		_draw_station(station)
	_draw_borders()
	_draw_names()


func _draw_selection() -> void:
	if selected.is_empty():
		return
	if not selected["is_territory"]:
		station_layer.draw_arc(_to_screen(selected["at"]), _station_size(selected) * 0.56, 0.0, TAU, 64, INK, 3.0, true)
		return
	var points = _area_outline(selected["angle"])
	for i in range(points.size()):
		points[i] = _to_screen(points[i])
	station_layer.draw_colored_polygon(points.slice(0, -1), Color(1.0, 1.0, 1.0, 0.07))
	var length := 0.0 # Along the whole outline, so that dashes stay regular on short pieces.
	for i in range(points.size() - 1):
		var piece = points[i].distance_to(points[i + 1])
		var from := 0.0
		while from < piece - 0.01:
			var to = minf(piece, from + DASH - fmod(length + from, DASH) + 0.001)
			if int((length + from) / DASH) % 2 == 0:
				station_layer.draw_line(points[i].lerp(points[i + 1], from / piece), points[i].lerp(points[i + 1], to / piece), INK, 3.0)
			from = to
		length += piece


func _draw_station(station: Dictionary) -> void:
	var at = _to_screen(station["at"])
	var size = _station_size(station)
	if not Rect2(Vector2.ZERO, SCREEN_SIZE).grow(size).has_point(at):
		return
	station_layer.draw_set_transform(at + (Vector2(0.03, 0.2) * size), 0.0, Vector2(1.0, 0.57))
	station_layer.draw_circle(Vector2.ZERO, size * 0.42, Color(0.03, 0.02, 0.07, 0.6))
	station_layer.draw_set_transform(Vector2.ZERO)
	var tint = Color.WHITE if _is_seen(station) else SHADOW_TINT
	var texture: Texture2D = textures[station["station"]]
	if texture != null:
		station_layer.draw_texture_rect(texture, Rect2(at - (Vector2.ONE * size * 0.5), Vector2.ONE * size), false, tint)
		return
	for layer in [[0.38, Color("1c2036")], [0.345, Color("8d97b3")], [0.28, Color("4a5270")]]:
		var hull = PackedVector2Array()
		for i in range(8):
			hull.append(at + (Vector2.from_angle((i + 0.5) * TAU / 8.0) * size * layer[0]))
		station_layer.draw_colored_polygon(hull, layer[1] * tint)
	if _is_seen(station):
		_draw_text(station["name"][0], at, int(size * 0.36), INK)


# Where the player's territories meet those of another faction. A click on an arrow selects the territory to attack.
func _border_arrows() -> Array:
	var arrows = []
	for territory in map.held_by(map.player_faction):
		for neighbor in map.neighbors_of(territory):
			if neighbor.owner != map.player_faction:
				var turn = signf(angle_difference(deg_to_rad(territory.angle), deg_to_rad(neighbor.angle)))
				var angle = territory.angle + (turn * MapWorld.TERRITORY_ANGLE * 0.5)
				arrows.append({"at": MapWorld.to_point(ARROW_RADIUS, angle), "angle": angle, "turn": turn, "target": neighbor.id})
	return arrows


func _draw_borders() -> void:
	var size = clampf(zoom * 2.2, 0.5, 1.0)
	for border in _border_arrows():
		station_layer.draw_set_transform(_to_screen(border["at"]), deg_to_rad(border["angle"]), Vector2.ONE * size)
		for left in [-17.0, 5.0]:
			var arrow = PackedVector2Array([
				Vector2(left, -20), Vector2(left + 16.0, 0), Vector2(left, 20),
				Vector2(left + 10.0, 20), Vector2(left + 26.0, 0), Vector2(left + 10.0, -20)
			])
			for i in range(arrow.size()):
				arrow[i].x *= border["turn"] # Towards the other faction.
			station_layer.draw_colored_polygon(arrow, Color.WHITE)
			arrow.append(arrow[0])
			station_layer.draw_polyline(arrow, Color("1c1530"), 2.5, true)
	station_layer.draw_set_transform(Vector2.ZERO)


func _draw_text(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var font = ThemeDB.fallback_font
	var width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline = (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	station_layer.draw_string(font, center + Vector2(-width * 0.5, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# Names of territories come first. A name that would cover another one is left out.
func _draw_names() -> void:
	var used: Array[Rect2] = []
	var order = stations.filter(func(station): return station["is_territory"])
	order += stations.filter(func(station): return station.has("main_of"))
	order += stations.filter(func(station): return not station["is_territory"] and not station.has("main_of"))
	for station in order:
		var is_territory: bool = station["is_territory"]
		var is_seen = _is_seen(station)
		if not is_territory and (not is_seen or (zoom < FAR_ZOOM and station != selected)):
			continue
		var text = station["name"] if is_seen else "?"
		var font_size = 16 if not is_territory or zoom < FAR_ZOOM else 20
		var width = ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 24.0
		var center = _to_screen(station["at"]) + Vector2(0.0, (_station_size(station) * 0.47) + (font_size * 0.5) + 2.0)
		var rect = Rect2(center - Vector2(width * 0.5, (font_size + 8.0) * 0.5), Vector2(width, font_size + 8.0))
		if used.any(func(other): return other.intersects(rect)):
			continue
		used.append(rect)
		station_layer.draw_rect(rect, Color("1c1530e0"))
		if is_territory:
			var color = world.owner_color(map.territories[station["territory"]])
			station_layer.draw_rect(Rect2(rect.position, Vector2(6.0, rect.size.y)), color)
			station_layer.draw_rect(Rect2(rect.position + Vector2(0.0, rect.size.y - 3.0), Vector2(width, 3.0)), color)
		_draw_text(text, center, font_size, INK)
