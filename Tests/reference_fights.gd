extends SceneTree
# Automated tests for the combat rules. Run from the project folder:
#   godot --headless --path . --script res://Tests/reference_fights.gd
# The exit code is 0 when everything passes, 1 otherwise.
#
# Ships are written as in docs/BALANCE.md: type, column, row (B31 = Bulwark, column 3, row 1).
# When stats are changed on purpose, update the expected results here, then run Simulations/update_docs.gd.

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")

const TYPES := {"R": "Railgun", "T": "Torpedo", "B": "Bulwark"}
# Expected HP is rounded in docs/BALANCE.md.
const HP_TOLERANCE := 1.0

# Player, enemy, expected HP of each player ship, expected HP of each enemy ship.
# Simulations/update_docs.gd copies them to docs/BALANCE.md.
const REFERENCE_FIGHTS := [
	["R31", "T31", [80], [0]],
	["T31", "B31", [45], [0]],
	["T31", "B41", [45], [0]],
	["B31", "R41", [100], [0]],
	["B31", "R31", [62.5], [50]],
	["B31", "B41", [70], [70]],
	["B31", "B31", [135], [135]],
	["R31", "R31", [0], [0]],
	["B31 T32", "R21 R41", [95, 0], [0, 0]],
	["T21 T31", "R21 R41", [0, 0], [80, 80]],
	["T21 T31", "R31", [45, 0], [0]]
]
# The battle pace must not change any of these results.
const PACES := [0.75, 1.0, 1.25]

# Example solutions: each must destroy every enemy of its fleet.
const SOLUTIONS := {
	"4 Railguns": "B150:0 B350:0 B550:0 R350:100",
	"4 Torpedo ships": "R50:0 R250:0 R450:0 R650:0",
	"4 Bulwarks": "T200:25 T350:25 T500:25 T650:25",
	"2 Bulwarks + 2 Railguns behind": "B250:25 T125:125 T325:125 T525:125",
	"2 Bulwarks + 2 Torpedo ships behind": "T225:50 T525:50 R100:150 R400:150",
	"1 Bulwark + 3 Railguns behind": "B75:50 B300:50 B525:50 B475:150",
	"2 Torpedo ships + 2 Railguns behind": "B700:50 R100:175 R275:175 R450:175",
	"2 Bulwarks + 1 Railgun + 1 Torpedo ship behind": "B300:0 T125:125 R325:125 T525:125"
}

var failures := 0


func _initialize() -> void:
	for pace in PACES:
		print("Battle pace %s" % pace)
		for fight in REFERENCE_FIGHTS:
			_test_reference_fight(pace, fight[0], fight[1], fight[2], fight[3])
		for fleet_name in SOLUTIONS:
			_test_solution(pace, fleet_name, SOLUTIONS[fleet_name])

	_test_shield()
	_test_torpedoes_before_volley()
	_test_volley_hits_both_sides()
	_test_volley_close_to_own_lane()
	_test_fast_run()

	var total = (PACES.size() * (REFERENCE_FIGHTS.size() + SOLUTIONS.size())) + 5
	print("%d of %d passed" % [total - failures, total])
	quit(1 if failures > 0 else 0)


func _test_reference_fight(pace: float, player: String, enemy: String, player_hp: Array, enemy_hp: Array) -> void:
	var sim = CombatSim.new()
	sim.pace = pace
	_add_ships(sim, true, player)
	_add_ships(sim, false, enemy)
	sim.run_to_end()

	var expected = player_hp + enemy_hp
	var actual = sim.ships.map(func(ship): return ship.hp if ship.alive else 0.0)
	var passed = true
	for i in range(expected.size()):
		# Survival must match exactly; only the amount of HP has a tolerance.
		if (expected[i] > 0) != (actual[i] > 0.0) or absf(expected[i] - actual[i]) > HP_TOLERANCE:
			passed = false
	_report(passed, "%s vs %s" % [player, enemy], "HP expected %s, got %s" % [expected, actual])


func _test_solution(pace: float, fleet_name: String, formation: String) -> void:
	var sim = CombatSim.new()
	sim.pace = pace
	_add_ships(sim, true, formation)
	for e in PrototypeShipData.ENEMY_FLEETS[fleet_name]:
		sim.add_ship(false, e["type"], e["place"])
	sim.run_to_end()
	var result = sim.result()
	_report(result["enemies_survived"] == 0, "%s beats %s" % [formation, fleet_name], str(result))


# The first Railgun shot breaks the shield without touching HP. The second destroys the ship.
func _test_shield() -> void:
	var sim = CombatSim.new()
	_add_ships(sim, true, "R31")
	_add_ships(sim, false, "T31")
	var target = sim.ships[1]
	var states = [] # Shield and HP after each hit.
	while not sim.no_more_shots_possible():
		sim.step()
		if not sim.hits.is_empty():
			states.append([target.shield, target.hp])
	_report(states == [[0.0, 45.0], [0.0, 0.0]], "R31 breaks the shield of T31, then destroys it", str(states))


# A Torpedo ship lands two torpedoes on a Bulwark, and destroys it, before its volley can fire.
func _test_torpedoes_before_volley() -> void:
	var failed = []
	for side in [75, 100, 125]:
		var sim = CombatSim.new()
		sim.add_ship(true, "Torpedo", Vector2(200, 0))
		sim.add_ship(false, "Bulwark", Vector2(200 + side, 0))
		var volley_fired = false
		while not sim.no_more_shots_possible():
			sim.step()
			volley_fired = volley_fired or sim.hits.any(func(hit): return hit.weapon.type == CombatSim.WeaponType.VOLLEY)
		if volley_fired or sim.ships[1].alive:
			failed.append(side)
	_report(failed.is_empty(), "two torpedoes destroy a Bulwark before its volley", "fails at sideways distances %s" % [failed])


# One volley hits every enemy in both side arcs at the same moment.
func _test_volley_hits_both_sides() -> void:
	var sim = CombatSim.new()
	sim.add_ship(true, "Bulwark", Vector2(375, 0))
	for x in [275, 475]:
		sim.add_ship(false, "Railgun", Vector2(x, 0))
	var most_hits = 0
	while not sim.no_more_shots_possible():
		sim.step()
		most_hits = maxi(most_hits, sim.hits.filter(func(hit): return hit.weapon.type == CombatSim.WeaponType.VOLLEY).size())
	_report(most_hits == 2, "one volley hits both sides at once", "%d enemies hit" % most_hits)


# The volley hits any enemy that is not exactly straight ahead, even one placement step sideways.
func _test_volley_close_to_own_lane() -> void:
	var survivors = []
	for side in [0, 25, 50]:
		var sim = CombatSim.new()
		sim.add_ship(true, "Bulwark", Vector2(375, 0))
		sim.add_ship(false, "Railgun", Vector2(375 + side, 0))
		sim.run_to_end()
		if sim.ships[1].alive:
			survivors.append(side)
	_report(survivors == [0], "only a Railgun exactly straight ahead escapes the volley", "survives at sideways distances %s" % [survivors])


# run_to_end() skips quiet moments. It must match the step-by-step battle seen in the game.
func _test_fast_run() -> void:
	seed(1)
	var battle_count = 100
	var differences = 0
	for i in range(battle_count):
		var fast = CombatSim.new()
		var stepped = CombatSim.new()
		for ship in range(4):
			var type = TYPES.values().pick_random()
			var place = Placement.snap(Vector2(randf() * CombatSim.FIELD_WIDTH, randf() * Placement.ZONE_DEPTH))
			for sim in [fast, stepped]:
				sim.add_ship(true, type, place)
		for e in PrototypeShipData.ENEMY_FLEETS[PrototypeShipData.FLEET_ORDER[i % PrototypeShipData.FLEET_ORDER.size()]]:
			for sim in [fast, stepped]:
				sim.add_ship(false, e["type"], e["place"])

		var duration = fast.run_to_end()
		var steps = 0
		while not stepped.no_more_shots_possible():
			stepped.step()
			steps += 1
		var state = func(ship): return [ship.hp, ship.y, ship.alive, ship.escaped]
		if fast.ships.map(state) != stepped.ships.map(state) or roundi(duration / CombatSim.FIXED_DT) != steps:
			differences += 1
	_report(differences == 0, "fast run matches step by step", "%d differences in %d random battles" % [differences, battle_count])


func _add_ships(sim: CombatSim, is_player: bool, formation: String) -> void:
	for code in formation.split(" "):
		sim.add_ship(is_player, TYPES[code[0]], CombatSim.read_place(code.substr(1)))


func _report(passed: bool, title: String, details: String) -> void:
	if not passed:
		failures += 1
	print("%s  %s: %s" % ["ok  " if passed else "FAIL", title, details])
