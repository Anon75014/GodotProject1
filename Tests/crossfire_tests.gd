extends SceneTree
# Automated tests for the Crossfire rules of PROTOTYPE.md. Run from the project folder:
#   godot --headless --path . --script res://Tests/crossfire_tests.gd
# The exit code is 0 when everything passes, 1 otherwise.

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const CrossfireMatch = preload("res://Scenes/Battle/crossfire_match.gd")
const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")

var failures := 0
var total := 0


func _initialize() -> void:
	_test_waves()
	_test_base_damage()
	_test_first_wave_matches_combat()
	_test_waves_repeat()
	_test_enemy_changes()
	_test_end()
	print("%d of %d passed" % [total - failures, total])
	quit(1 if failures > 0 else 0)


func _fleet(fleet_name: String) -> Array:
	return PrototypeShipData.ENEMY_FLEETS[fleet_name].duplicate(true)


# Every wave launches on time, with full HP.
func _test_waves() -> void:
	for interval in [10.0, 20.0]:
		var game = CrossfireMatch.new(interval, _fleet("4 Railguns"), _fleet("4 Bulwarks"))
		var times = []
		var full_hp = true
		while game.time() < (interval * 2.0) + 1.0:
			var before = game.time()
			game.step()
			if not game.launched.is_empty():
				times.append(roundi(before))
				full_hp = full_hp and game.launched.size() == 8
		_report(times == [0, int(interval), int(interval * 2)] and full_hp, "a full wave every %d s" % interval, str(times))


# A lone ship reaches the base after 1220 units and hits it once, for its share of HP left.
func _test_base_damage() -> void:
	var game = CrossfireMatch.new(20.0, [{"type": "Railgun", "place": Vector2(375, 0)}], [])
	var hits = []
	while game.time() < 19.0:
		if game.time() > 1.0:
			game.sim.ships[0].hp = 40.0
		game.step()
		for hit in game.base_hits:
			hits.append([hit.damage, snappedf(game.time(), 0.1)])
	_report(hits == [[5.0, 15.3]], "a Railgun with half its HP deals 5 once, after 15.3 s", str(hits))
	_report(game.enemy_base_hp == 145.0 and game.player_base_hp == 150.0, "only the enemy base is hit", "%s / %s" % [game.player_base_hp, game.enemy_base_hp])


# Until the next wave, a Crossfire wave gives the same survivors as Combat Test.
func _test_first_wave_matches_combat() -> void:
	var differences = 0
	for a in PrototypeShipData.FLEET_ORDER:
		for b in PrototypeShipData.FLEET_ORDER:
			var combat = CombatSim.new()
			for ship in _fleet(a):
				combat.add_ship(true, ship["type"], ship["place"])
			for ship in _fleet(b):
				combat.add_ship(false, ship["type"], ship["place"])
			combat.run_to_end()
			var game = CrossfireMatch.new(20.0, _fleet(a), _fleet(b))
			while game.time() < 19.0:
				game.step()
			var hp = func(ship): return ship.hp if ship.alive else 0.0
			if combat.ships.map(hp) != game.sim.ships.map(hp):
				differences += 1
	_report(differences == 0, "a wave gives the same result as Combat Test", "%d differences in 64 battles" % differences)


# At 20 s, waves never meet, so fixed fleets repeat the same wave.
func _test_waves_repeat() -> void:
	var game = CrossfireMatch.new(20.0, _fleet("2 Bulwarks + 2 Railguns behind"), _fleet("2 Bulwarks + 1 Railgun + 1 Torpedo ship behind"))
	game.enemy_adapts = false
	var waves = [0.0, 0.0, 0.0]
	while game.time() < 60.0:
		game.step()
		for hit in game.base_hits:
			waves[game.wave - 1] += hit.damage
	_report(waves[0] > 0.0 and is_equal_approx(waves[0], waves[1]) and is_equal_approx(waves[0], waves[2]), "fixed fleets repeat the same wave at 20 s", str(waves))


# One ship changes in waves 3, 5, 7... It is announced one wave ahead and stays where it was.
func _test_enemy_changes() -> void:
	var problems = []
	for player_fleet in PrototypeShipData.FLEET_ORDER:
		for enemy_fleet in PrototypeShipData.FLEET_ORDER:
			var game = CrossfireMatch.new(20.0, _fleet(player_fleet), _fleet(enemy_fleet))
			game.player_base_hp = INF
			game.enemy_base_hp = INF
			var previous = _fleet(enemy_fleet)
			var problem = ""
			while game.wave < 9:
				var announced = game.enemy_change.duplicate()
				game.step()
				if game.launched.is_empty():
					continue
				var ships = game.launched.filter(func(ship): return not ship.is_player)
				var changed = []
				for i in range(4):
					if ships[i].type != previous[i]["type"]:
						changed.append(i)
						if announced.is_empty() or announced["index"] != i or announced["to"] != ships[i].type:
							problem = "wave %d not announced" % game.wave
					if ships[i].x != previous[i]["place"].x:
						problem = "wave %d moved" % game.wave
					previous[i]["type"] = ships[i].type
				if changed.size() > (1 if game.wave > 1 and game.wave % 2 == 1 else 0):
					problem = "wave %d changes %s" % [game.wave, changed]
			if problem != "":
				problems.append("%s against %s: %s" % [player_fleet, enemy_fleet, problem])
	_report(problems.is_empty(), "the enemy changes at most one ship, announced, every two waves", "%d problems in 64 matches %s" % [problems.size(), problems])
	var game = CrossfireMatch.new(20.0, _fleet("4 Railguns"), _fleet("4 Torpedo ships"))
	while game.time() < 21.0:
		game.step()
	_report(game.enemy_change == {"index": 0, "from": "Torpedo", "to": "Bulwark"}, "against Railguns, a Torpedo ship becomes a Bulwark", str(game.enemy_change))


func _test_end() -> void:
	var game = CrossfireMatch.new(20.0, _fleet("4 Railguns"), _fleet("4 Torpedo ships"))
	while game.result == CrossfireMatch.Result.NONE and game.time() < 500.0:
		game.enemy_formation = _fleet("4 Torpedo ships")
		game.step()
	_report(game.result == CrossfireMatch.Result.PLAYER and game.enemy_base_hp <= 0.0, "the match ends when a base falls", "wave %d, %d s" % [game.wave, game.time()])

	game = CrossfireMatch.new(20.0, _fleet("4 Railguns"), _fleet("4 Railguns"))
	game.enemy_adapts = false
	while game.result == CrossfireMatch.Result.NONE and game.time() < 500.0:
		game.step()
	_report(game.result == CrossfireMatch.Result.DRAW and roundi(game.time()) == 480, "equal fleets draw after 8 minutes", "%d s" % game.time())


func _report(passed: bool, title: String, details: String) -> void:
	total += 1
	if not passed:
		failures += 1
	print("%s  %s: %s" % ["ok  " if passed else "FAIL", title, details])
