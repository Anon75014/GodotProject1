extends SubViewport
# Everything on the campaign map except stations, labels and the panel: the sky, both rings, the planet and the fog.
# Drawn at a low resolution, then enlarged by the screen, for a pixel look. Only a display: it decides nothing.
#
# Distances are in units: the planet's radius is 1000. Angles are in degrees, clockwise from the top.

const CampaignMap = preload("res://Scenes/Campaign/campaign_map.gd")
const PLANET_SHADER = preload("res://Scenes/Campaign/planet.gdshader")
const FOG_SHADER = preload("res://Scenes/Campaign/map_fog.gdshader")
const ROCK_SHADER = preload("res://Scenes/Campaign/rocks.gdshader")

const PIXEL := 1.75 # Screen pixels for each pixel drawn here.
const TERRITORY_ANGLE := 45.0
const AIR_RADIUS := 1190.0
const FOG_SIZE := 9000.0
const FOG_DARKNESS := {CampaignMap.Sight.OWN: 0.0, CampaignMap.Sight.BORDER: 0.18, CampaignMap.Sight.HIDDEN: 0.74}
const HIDDEN_COLOR := Color("8d84a8")

# The artificial ring: from, to, and how uneven the edges are.
const TRACKS := [[1275.0, 1345.0, 14.0], [1425.0, 1595.0, 26.0], [1675.0, 1745.0, 18.0]]
const BRIDGES := [[1335.0, 1440.0], [1585.0, 1690.0]]
const OUTLINE := 7.0

# The natural ring.
const BANDS := [[2010.0, 2190.0, Color("5d4438")], [2205.0, 2420.0, Color("7a5b45")], [2475.0, 2690.0, Color("6a4c40")], [2705.0, 2830.0, Color("4a3536")]]
const ROCK_COLORS := [Color("c79a72"), Color("a37a5e"), Color("e0b98c"), Color("82604f")]
const LANES := 4 # Per band. The rocks of a lane turn together, inner lanes faster.
const ROCKS_PER_LANE := 262

const STARS := 420
const SHIPS := 46 # Tiny ones, along the artificial ring.

var map: CampaignMap
var fog_enabled := true

var _random := RandomNumberGenerator.new()
var _shapes := [] # For each territory: the pieces of the artificial ring.
var _cables := []
var _stars := []
var _ships := [] # {"radius", "angle", "speed"}
var _lanes := [] # {"node", "speed"}
var _camera := Vector2.ZERO

var _sky: Node2D
var _world: Node2D
var _ring: Node2D
var _ship_layer: Node2D
var _fog: ColorRect
var _rock_material: ShaderMaterial


static func to_point(radius: float, angle: float) -> Vector2:
	return Vector2(sin(deg_to_rad(angle)), -cos(deg_to_rad(angle))) * radius


# station_angles: where the middle track gets wider, under a station.
func setup(for_map: CampaignMap, screen_size: Vector2, station_angles: Array) -> void:
	map = for_map
	size = Vector2i((screen_size / PIXEL).ceil())
	msaa_2d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_random.seed = 11 # The map always looks the same.
	for territory in map.territories:
		_shapes.append(_build_shape(territory, station_angles))
	for i in range(24):
		_cables.append((i * 15.0) + _random.randf_range(1.0, 9.0))
	for i in range(STARS):
		var tint = [Color.WHITE, Color.WHITE, Color("ffc9e6"), Color("a9d8ff")][_random.randi() % 4]
		_stars.append({
			"at": Vector2(_random.randf(), _random.randf()), "size": 2.0 if _random.randf() < 0.08 else 1.0,
			"color": Color(tint, _random.randf_range(0.25, 0.95))
		})
	for i in range(SHIPS):
		_ships.append({
			"radius": [1385.0, 1635.0, 1770.0, 1220.0][i % 4] + _random.randf_range(-14.0, 14.0),
			"angle": _random.randf_range(0.0, 360.0), "speed": _random.randf_range(0.25, 0.6) * (1.0 if i % 2 == 1 else -1.0)
		})
	_build_layers()
	refresh()


func _build_layers() -> void:
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([Color("2a1740"), Color("160f2a"), Color("0d0a1a")])
	var texture = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2.ONE
	var background = TextureRect.new()
	background.texture = texture
	background.size = size
	add_child(background)

	_sky = _add_layer(self, _draw_sky)
	_world = Node2D.new()
	add_child(_world)
	_add_layer(_world, _draw_bands)
	_build_rocks()
	_add_square(AIR_RADIUS, PLANET_SHADER)
	_ring = _add_layer(_world, _draw_ring)
	_ship_layer = _add_layer(_world, _draw_ships)
	_fog = _add_square(FOG_SIZE, FOG_SHADER)
	_fog.material.set_shader_parameter("half_size", FOG_SIZE)
	_fog.material.set_shader_parameter("first_angle", map.territories[0].angle)


func _add_layer(parent: Node, action: Callable) -> Node2D:
	var layer = Node2D.new()
	layer.draw.connect(action.bind(layer))
	parent.add_child(layer)
	return layer


func _add_square(half_size: float, shader: Shader) -> ColorRect:
	var square = ColorRect.new()
	square.position = Vector2.ONE * -half_size
	square.size = Vector2.ONE * half_size * 2.0
	square.material = ShaderMaterial.new()
	square.material.shader = shader
	_world.add_child(square)
	return square


# --- Shapes ---

func _quad(from_radius: float, to_radius: float, from_angle: float, to_angle: float) -> PackedVector2Array:
	return PackedVector2Array([
		to_point(from_radius, from_angle), to_point(to_radius, from_angle),
		to_point(to_radius, to_angle), to_point(from_radius, to_angle)
	])


# Three tracks of uneven plates, with bridges between them.
func _build_shape(territory: CampaignMap.Territory, station_angles: Array) -> Dictionary:
	var shape = {"plates": [], "decks": [], "bridges": [], "outlines": [], "seams": PackedVector2Array(), "lights": []}
	var first = territory.angle - (TERRITORY_ANGLE * 0.5) + (0.5 if territory.id % 2 == 1 else 2.0)
	var last = territory.angle + (TERRITORY_ANGLE * 0.5) - (2.0 if territory.id % 2 == 1 else 0.5)
	for track in TRACKS:
		var from = first
		while from < last - 1.0:
			var to = minf(last, from + _random.randf_range(9.0, 17.0))
			if last - to < 4.0:
				to = last
			_add_plate(shape, track, from, to, station_angles)
			from = to + (_random.randf_range(0.5, 1.1) if _random.randf() < 0.55 and to < last else 0.0)
	for bridge in BRIDGES:
		for i in range(4):
			var middle = first + 3.0 + ((last - first - 6.0) * (i + _random.randf_range(0.15, 0.85)) / 4.0)
			var half = _random.randf_range(0.35, 0.8)
			shape["bridges"].append(_quad(bridge[0], bridge[1], middle - half, middle + half))
	return shape


func _add_plate(shape: Dictionary, track: Array, from: float, to: float, station_angles: Array) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var uneven: float = track[2]
	var angle = from
	while angle < to - 0.01:
		var next = minf(to, angle + _random.randf_range(0.9, 2.1))
		var inside = track[0] + snappedf(_random.randf_range(-uneven, uneven), 7.0)
		var outside = track[1] + snappedf(_random.randf_range(-uneven, uneven), 7.0)
		if track == TRACKS[1] and station_angles.any(func(at): return absf(angle_difference(deg_to_rad(at), deg_to_rad(angle))) < deg_to_rad(8.0)):
			inside -= 35.0
			outside += 35.0
		shape["plates"].append(_quad(inside, outside, angle, next))
		if _random.randf() < 0.6 and next - angle > 0.5:
			shape["decks"].append(_quad(inside + 18.0, outside - 18.0, angle + 0.2, next - 0.2))
		shape["seams"].append_array([to_point(inside, next), to_point(outside, next)])
		for i in range(3):
			if _random.randf() < 0.75:
				var at = to_point(_random.randf_range(inside + 4.0, outside - 4.0), _random.randf_range(angle, next))
				shape["lights"].append({"at": at, "is_owner": _random.randf() < 0.45})
		outer.append_array([to_point(outside, angle), to_point(outside, next)])
		inner.append_array([to_point(inside, angle), to_point(inside, next)])
		angle = next
	inner.reverse()
	outer.append_array(inner)
	outer.append(outer[0])
	shape["outlines"].append(outer)


func _build_rocks() -> void:
	# One rock of radius 1: a dark edge, and a lighter top on the side of the light. Each rock has its own color.
	var points = PackedVector2Array()
	var colors = PackedColorArray()
	for face in [{"at": Vector2.ZERO, "radius": 1.0, "color": Color(0.32, 0.3, 0.36)}, {"at": Vector2(-0.14, -0.16), "radius": 0.7, "color": Color.WHITE}]:
		for i in range(7):
			points.append(face["at"])
			for corner in [i, (i + 1) % 7]:
				points.append(face["at"] + (Vector2.from_angle(corner * TAU / 7.0) * face["radius"] * (0.78 if corner % 2 == 0 else 1.0)))
			for k in range(3):
				colors.append(face["color"])
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	_rock_material = ShaderMaterial.new()
	_rock_material.shader = ROCK_SHADER
	for band in BANDS:
		for lane in range(LANES):
			var width = (band[1] - band[0]) / LANES
			var from = band[0] + (lane * width)
			var rocks = MultiMesh.new()
			rocks.use_colors = true
			rocks.use_custom_data = true
			rocks.mesh = mesh
			rocks.instance_count = ROCKS_PER_LANE
			for i in range(ROCKS_PER_LANE):
				var kind = _random.randf()
				var radius = _random.randf_range(16.0, 30.0) if kind > 0.985 else _random.randf_range(7.0, 13.0) if kind > 0.8 else _random.randf_range(2.5, 6.0)
				var at = to_point(_random.randf_range(from, from + width), _random.randf_range(0.0, 360.0))
				rocks.set_instance_transform_2d(i, Transform2D(_random.randf_range(0.0, TAU), Vector2.ONE * radius, 0.0, at))
				rocks.set_instance_color(i, ROCK_COLORS[_random.randi() % ROCK_COLORS.size()])
				rocks.set_instance_custom_data(i, Color(radius, 0.0, 0.0, 0.0))
			var node = MultiMeshInstance2D.new()
			node.multimesh = rocks
			node.material = _rock_material
			_world.add_child(node)
			_lanes.append({"node": node, "speed": deg_to_rad(0.0026 * (3200.0 - from))})


# --- Drawing ---

# Called when the owner of a territory or the fog changes.
func refresh() -> void:
	var darkness = PackedFloat32Array()
	for territory in map.territories:
		darkness.append(FOG_DARKNESS[map.sight(territory)])
	_fog.material.set_shader_parameter("darkness", darkness)
	_fog.visible = fog_enabled
	_ring.queue_redraw()


# zoom: screen pixels per unit.
func set_camera(at: Vector2, zoom: float) -> void:
	_camera = at
	var small_zoom = zoom / PIXEL
	_world.scale = Vector2.ONE * small_zoom
	_world.position = (Vector2(size) * 0.5) - (at * small_zoom)
	_rock_material.set_shader_parameter("smallest", 0.5 / small_zoom)
	_sky.queue_redraw()


func advance(delta: float) -> void:
	for lane in _lanes:
		lane["node"].rotation = wrapf(lane["node"].rotation + (lane["speed"] * delta), 0.0, TAU)
	for ship in _ships:
		ship["angle"] += ship["speed"] * delta
	_ship_layer.queue_redraw()


func owner_color(territory: CampaignMap.Territory) -> Color:
	if fog_enabled and map.sight(territory) == CampaignMap.Sight.HIDDEN:
		return HIDDEN_COLOR
	return CampaignMap.FACTIONS[territory.owner]["color"]


func _draw_sky(layer: Node2D) -> void:
	for star in _stars:
		var at: Vector2 = (star["at"] * Vector2(size) - (_camera * 0.02)).posmodv(Vector2(size)).floor()
		layer.draw_rect(Rect2(at, Vector2.ONE * star["size"]), star["color"])


func _draw_bands(layer: Node2D) -> void:
	for band in BANDS:
		var width: float = band[1] - band[0]
		layer.draw_arc(Vector2.ZERO, (band[0] + band[1]) * 0.5, 0.0, TAU, 256, Color(band[2], 0.5), width)
		for i in range(4):
			var stripe = Color("e3b88a") if i % 2 == 1 else Color("2c1d26")
			layer.draw_arc(Vector2.ZERO, band[0] + (width * (i + 0.5) / 4.0), 0.0, TAU, 256, Color(stripe, 0.14), width / 11.0)


func _draw_ring(layer: Node2D) -> void:
	# Cables that hang towards the planet.
	for angle in _cables:
		var from = to_point(1285.0, angle)
		var to = to_point(1055.0, angle)
		layer.draw_polyline_colors([from, to], [Color("fff6cf"), Color("8fe6ff66")], 5.0)
		layer.draw_circle(to, 11.0, Color("fff6cf"))

	layer.draw_set_transform(Vector2(10.0, 20.0)) # Shadow.
	for shape in _shapes:
		for quad in shape["bridges"] + shape["plates"]:
			layer.draw_primitive(quad, [Color("0b0816")], [])
	layer.draw_set_transform(Vector2.ZERO)

	# Links between neighbors in the ring.
	for i in range(map.territories.size()):
		for radius in [1310.0, 1510.0, 1710.0] if i % 2 == 0 else [1510.0]:
			var link = _quad(radius - 13.0, radius + 13.0, (i * TERRITORY_ANGLE) - 2.6, (i * TERRITORY_ANGLE) + 2.6)
			layer.draw_primitive(link, [Color("59607a")], [])
			link.append(link[0])
			layer.draw_polyline(link, Color("a4aec6"), 4.0)

	for territory in map.territories:
		var shape = _shapes[territory.id]
		var color = owner_color(territory)
		for quad in shape["bridges"]:
			layer.draw_primitive(quad, [Color("474d66")], [])
		for quad in shape["plates"]:
			layer.draw_primitive(quad, [Color("687089").lerp(color, 0.3)], [])
		for quad in shape["decks"]:
			layer.draw_primitive(quad, [Color("4f566f").lerp(color, 0.3)], [])
		layer.draw_multiline(shape["seams"], Color("2c3046"), 4.0)
		for outline in shape["outlines"]:
			layer.draw_polyline(outline, color, OUTLINE)
		for light in shape["lights"]:
			layer.draw_rect(Rect2(light["at"], Vector2.ONE * 7.0), color if light["is_owner"] else Color("ffe9b0"))


func _draw_ships(layer: Node2D) -> void:
	for ship in _ships:
		layer.draw_rect(Rect2(to_point(ship["radius"], ship["angle"]), Vector2.ONE * 9.0), Color.WHITE)
