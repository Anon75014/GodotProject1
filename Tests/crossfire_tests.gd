extends SceneTree
# Automated tests for the Crossfire rules of docs/CROSSFIRE.md. Run from the project folder:
#   godot --headless --path . --script res://Tests/crossfire_tests.gd
# The exit code is 0 when everything passes, 1 otherwise.

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const CrossfireMatch = preload("res://Scenes/Battle/crossfire_match.gd")
const CrossfireAI = preload("res://Scenes/Battle/crossfire_ai.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")
const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")

var failures := 0
var total := 0


func _initialize() -> void:
	_test_waves_and_income()
	_test_shop()
	_test_base_damage()
	_test_first_wave_matches_combat()
	_test_scouting()
	_test_opponents()
	_test_opponent_sees_no_more_than_player()
	_test_fast_run()
	_test_end()
	print("%d of %d passed" % [total - failures, total])
	quit(1 if failures > 0 else 0)


func _buy_fleet(game: CrossfireMatch, side: CrossfireMatch.Fleet, fleet_name: String) -> void:
	for ship in PrototypeShipData.ENEMY_FLEETS[fleet_name]:
		side.scrap += CrossfireMatch.SHIP_COST
		game.buy(side, ship["type"], ship["place"])


func _run(game: CrossfireMatch, until: float) -> void:
	while game.time() < until:
		game.step()


# The whole fleet launches every 20 s with full HP, and each launch pays the income.
func _test_waves_and_income() -> void:
	var game = CrossfireMatch.new()
	_buy_fleet(game, game.player, "4 Railguns")
	_buy_fleet(game, game.enemy, "4 Bulwarks")
	var launches = []
	while game.time() < 41.0:
		var before = game.time()
		game.step()
		if not game.launched.is_empty():
			launches.append([roundi(before), game.launched.size(), game.player.scrap])
	var income = CrossfireMatch.START_INCOME
	var start = CrossfireMatch.START_SCRAP
	_report(launches == [[0, 8, start + income], [20, 8, start + (2 * income)], [40, 8, start + (3 * income)]], "a full wave and its income every 20 s", str(launches))


func _test_shop() -> void:
	var game = CrossfireMatch.new()
	var side = game.player
	var ship = game.buy(side, "Railgun", Vector2(375, 0))
	_report(ship != null and side.scrap == CrossfireMatch.START_SCRAP - CrossfireMatch.SHIP_COST, "buying a ship costs its price", "%d scrap" % side.scrap)
	_report(game.buy(side, "Railgun", Vector2(400, 50)) == null, "ships cannot be too close", "")
	_report(game.move(side, ship, Vector2(400, 0)) and ship.place == Vector2(400, 0), "a ship can move close to where it was", str(ship.place))
	game.sell(side, ship)
	_report(side.scrap == CrossfireMatch.START_SCRAP and side.ships.is_empty(), "a new ship sells at full price", "%d scrap" % side.scrap)

	ship = game.buy(side, "Railgun", Vector2(375, 0))
	game.step()
	var before = side.scrap
	game.sell(side, ship)
	_report(side.scrap - before == 70, "a ship that fought sells for 70%", "%d scrap" % (side.scrap - before))

	side.scrap = 5000
	for i in range(14):
		game.buy(side, "Bulwark", Vector2(50 + (100 * (i % 7)), 100 * (i / 7)))
	_report(side.ships.size() == CrossfireMatch.MAX_SHIPS, "a fleet has at most 10 ships", str(side.ships.size()))

	side.scrap = CrossfireMatch.INCOME_UPGRADE_COST
	var bought = [game.buy_income(side), game.buy_income(side)]
	_report(bought == [true, false] and side.income == CrossfireMatch.START_INCOME + CrossfireMatch.INCOME_UPGRADE and side.scrap == 0, "an income upgrade costs its price", "%s, income %d" % [bought, side.income])


# A lone ship reaches the base after 1300 units and hits it once, for its share of HP left.
func _test_base_damage() -> void:
	var game = CrossfireMatch.new()
	game.buy(game.player, "Railgun", Vector2(375, 0))
	var hits = []
	while game.time() < 19.0:
		if game.time() > 1.0:
			game.sim.ships[0].hp = 40.0
		game.step()
		for hit in game.base_hits:
			hits.append([hit.damage, snappedf(game.time(), 0.1)])
	_report(hits == [[5.0, 16.3]], "a Railgun with half its HP deals 5 once, after 16.3 s", str(hits))
	_report(game.enemy.base_hp == CrossfireMatch.BASE_HP - 5.0 and game.player.base_hp == CrossfireMatch.BASE_HP, "only the enemy base is hit", "%s / %s" % [game.player.base_hp, game.enemy.base_hp])


# The longer field only delays the fight: a Crossfire wave gives the same survivors as Combat Test.
# It is over before the next wave, even for ships at the back.
func _test_first_wave_matches_combat() -> void:
	var differences = 0
	for a in PrototypeShipData.FLEET_ORDER:
		for b in PrototypeShipData.FLEET_ORDER:
			var combat = CombatSim.new()
			for ship in PrototypeShipData.ENEMY_FLEETS[a]:
				combat.add_ship(true, ship["type"], ship["place"])
			for ship in PrototypeShipData.ENEMY_FLEETS[b]:
				combat.add_ship(false, ship["type"], ship["place"])
			combat.run_to_end()
			var game = CrossfireMatch.new()
			_buy_fleet(game, game.player, a)
			_buy_fleet(game, game.enemy, b)
			_run(game, 19.9)
			var is_over = not game.sim.ships.any(func(ship): return ship.is_active())
			var hp = func(ship): return ship.hp if ship.alive else 0.0
			if combat.ships.map(hp) != game.sim.ships.map(hp) or not is_over:
				differences += 1
	_report(differences == 0, "a wave gives the same result as Combat Test", "%d differences in 64 battles" % differences)


# A side sees the last wave, then the next one once a ship is close to the opposing base, until the next launch.
func _test_scouting() -> void:
	var game = CrossfireMatch.new()
	game.buy(game.player, "Railgun", Vector2(50, 0))
	_report(game.known_ships(game.player).is_empty(), "nothing is known before the first wave", "")
	game.buy(game.enemy, "Torpedo", Vector2(700, 0))
	_run(game, 5.0)
	game.buy(game.enemy, "Bulwark", Vector2(500, 0))
	var before = game.known_ships(game.player).size()
	var scouted_at = 0.0
	while scouted_at == 0.0 and game.time() < 19.0:
		game.step()
		if game.player.has_scouted:
			scouted_at = snappedf(game.time(), 0.1)
	_report(before == 1 and scouted_at == 11.3 and game.known_ships(game.player).size() == 2, "a ship scouts the next wave after 11.3 s", "%d ship known, then %d, at %s s" % [before, game.known_ships(game.player).size(), scouted_at])
	_run(game, 20.5)
	_report(not game.player.has_scouted, "scouting ends with the next launch", "")


# Every opponent plays by the rules, all match long, and against every other.
func _test_opponents() -> void:
	var problems = []
	for a in CrossfireAI.STYLES:
		for b in CrossfireAI.STYLES:
			var game = CrossfireMatch.new()
			game.controllers = [CrossfireAI.new(true, CrossfireAI.STYLES[a], 1), CrossfireAI.new(false, CrossfireAI.STYLES[b], 2)]
			for wave in range(1, 13):
				game.run_to_end(wave)
				for side in [game.player, game.enemy]:
					var too_close = side.ships.any(func(ship): return not game.can_place(side, ship.place, ship))
					var outside = side.ships.any(func(ship): return Placement.snap(ship.place) != ship.place)
					if side.scrap < 0 or side.ships.is_empty() or side.ships.size() > CrossfireMatch.MAX_SHIPS or too_close or outside:
						problems.append("%s against %s, wave %d" % [a, b, wave])
	_report(problems.is_empty(), "opponents respect the rules", "%d problems %s" % [problems.size(), problems])


# Its choices must not change with a player purchase that it has not seen.
func _test_opponent_sees_no_more_than_player() -> void:
	var choices = []
	for secret in ["Railgun", "Torpedo", "Bulwark"]:
		var game = CrossfireMatch.new()
		game.controllers = [CrossfireAI.new(false, CrossfireAI.STYLES["Adapter"], 5)]
		_buy_fleet(game, game.player, "4 Railguns")
		_run(game, 5.0)
		game.player.scrap = 1000
		for x in [225, 525]:
			game.buy(game.player, secret, Vector2(x, 200))
		_run(game, 9.0)
		choices.append(game.enemy.ships.map(func(ship): return [ship.type, ship.place]))
	_report(choices[0] == choices[1] and choices[1] == choices[2], "opponents do not see hidden purchases", "")


# run_to_end() skips quiet moments. It must match the step-by-step match seen in the game.
func _test_fast_run() -> void:
	var differences = 0
	var styles = CrossfireAI.STYLES.values()
	for i in range(3):
		var states = []
		for fast in [true, false]:
			var game = CrossfireMatch.new()
			game.controllers = [CrossfireAI.new(true, styles[i], i), CrossfireAI.new(false, styles[(i + 1) % 3], 10 + i)]
			if fast:
				game.run_to_end(6)
			else:
				while game.wave < 6:
					game.step()
			var ship_state = func(ship): return [ship.type, ship.place]
			states.append([game.time(), game.player.base_hp, game.enemy.base_hp, game.player.scrap, game.enemy.scrap, game.player.ships.map(ship_state), game.enemy.ships.map(ship_state)])
		if str(states[0]) != str(states[1]):
			differences += 1
	_report(differences == 0, "fast run matches step by step", "%d differences in 3 matches" % differences)


func _test_end() -> void:
	var game = CrossfireMatch.new()
	_buy_fleet(game, game.player, "4 Railguns")
	_buy_fleet(game, game.enemy, "4 Torpedo ships")
	game.enemy.base_hp = 30.0
	game.run_to_end()
	_report(game.result == CrossfireMatch.Result.PLAYER and game.enemy.base_hp <= 0.0, "the match ends when a base falls", "wave %d, %d s" % [game.wave, game.time()])

	game = CrossfireMatch.new()
	_buy_fleet(game, game.player, "4 Railguns")
	_buy_fleet(game, game.enemy, "4 Railguns")
	game.run_to_end()
	_report(game.result == CrossfireMatch.Result.DRAW and roundi(game.time()) == 480, "equal fleets draw after 8 minutes", "%d s" % game.time())


func _report(passed: bool, title: String, details: String) -> void:
	total += 1
	if not passed:
		failures += 1
	print("%s  %s: %s" % ["ok  " if passed else "FAIL", title, details])
