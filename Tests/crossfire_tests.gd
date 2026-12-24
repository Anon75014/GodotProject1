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
	_test_start_wave()
	_test_shop()
	_test_base_damage()
	_test_passives()
	_test_escort_shield()
	_test_actives()
	_test_turret()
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


# The whole fleet launches every 25 s with full HP, and the income is paid once each fight is over.
func _test_waves_and_income() -> void:
	var game = CrossfireMatch.new()
	_buy_fleet(game, game.player, "4 Railguns")
	_buy_fleet(game, game.enemy, "4 Bulwarks")
	var launches = []
	while game.time() < 51.0:
		var before = game.time()
		game.step()
		if not game.launched.is_empty():
			launches.append([roundi(before), game.launched.size(), game.player.scrap])
	var income = CrossfireMatch.BASE_INCOME + (4 * CrossfireMatch.SHIP_INCOME)
	var start = CrossfireMatch.START_SCRAP
	_report(launches == [[0, 8, start], [25, 8, start + income], [50, 8, start + (2 * income)]], "a full wave and its income every 25 s", str(launches))
	_report(income == 100, "4 ships bring 100 scrap per wave", str(income))


# Income comes with the end of the fight, for the ships that were launched. Skipping the wait changes nothing.
func _test_start_wave() -> void:
	var game = CrossfireMatch.new()
	game.buy(game.player, "Railgun", Vector2(375, 0))
	_run(game, 16.0)
	var during = [game.is_wave_over(), game.player.scrap]
	game.buy(game.player, "Bulwark", Vector2(500, 0))
	_run(game, 17.0)
	_report(during == [false, 300] and game.is_wave_over() and game.player.scrap == 270, "income is paid when the fight is over", "%s, then %d scrap" % [during, game.player.scrap])

	var states = []
	for skips in [true, false]:
		game = CrossfireMatch.new()
		game.controllers = [CrossfireAI.new(true, CrossfireAI.STYLES["Defender"], 1), CrossfireAI.new(false, CrossfireAI.STYLES["Adapter"], 2)]
		while game.wave < 12 and game.result == CrossfireMatch.Result.NONE:
			game.step()
			if skips and game.is_wave_over():
				game.skip_to_launch()
		states.append(str([game.time(), game.wave, game.player.base_hp, game.enemy.base_hp, game.player.scrap, game.enemy.scrap, game.enemy.ships.map(func(ship): return [ship.type, ship.place])]))
	_report(states[0] == states[1], "starting a wave early gives the same match as waiting", "")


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



# A lone ship reaches the base after 1300 units and hits it once, for its weight and explosives, times its share of HP left.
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
	_report(hits == [[7.5, 16.3]], "a Railgun with half its HP deals 7.5 once, after 16.3 s", str(hits))
	_report(game.enemy.base_hp == CrossfireMatch.BASE_HP - 7.5 and game.player.base_hp == CrossfireMatch.BASE_HP, "only the enemy base is hit", "%s / %s" % [game.player.base_hp, game.enemy.base_hp])
	var full = ["Railgun", "Torpedo", "Bulwark"].map(func(type): return snappedf(CrossfireMatch.base_damage(type, 1.0), 0.1))
	_report(str(full) == "[15.0, 19.2, 18.0]", "base damage with full HP", str(full))


func _test_passives() -> void:
	var game = CrossfireMatch.new()
	var side = game.player
	side.scrap = 1000
	var bought = [game.buy_passive(side, "Railgun"), game.buy_passive(side, "Railgun")]
	_report(bought == [true, false] and side.scrap == 800, "a passive upgrade is bought once", "%s, %d scrap" % [bought, side.scrap])

	# Long barrels: the first shot comes from 700 units instead of 650. Heavy warheads: a ship 150 units away is hit too.
	var first_shots = []
	for upgraded in [false, true]:
		var sim = CombatSim.new()
		var railgun = sim.add_ship(true, "Railgun", Vector2(375, 0), upgraded)
		var target = sim.add_ship(false, "Torpedo", Vector2(375, 0))
		while sim.hits.is_empty():
			sim.step()
		first_shots.append(roundi(railgun.distance_ahead(target) / 10.0) * 10)
	_report(first_shots == [650, 700], "Long barrels shoot from 700 units", str(first_shots))
	var splashed = []
	for upgraded in [false, true]:
		var sim = CombatSim.new()
		sim.add_ship(true, "Torpedo", Vector2(375, 0), upgraded)
		sim.add_ship(false, "Bulwark", Vector2(375, 0)).weapons.clear()
		sim.add_ship(false, "Railgun", Vector2(525, 0)).weapons.clear()
		while sim.explosions.is_empty():
			sim.step()
		splashed.append(sim.explosions[0].hits.size())
	_report(splashed == [1, 2], "Heavy warheads hit 150 units around", str(splashed))


# The nearest ship behind a Bulwark, one per Bulwark, never the same one twice.
func _test_escort_shield() -> void:
	var game = CrossfireMatch.new()
	game.player.scrap = 2000
	for ship in [["Bulwark", Vector2(200, 0)], ["Bulwark", Vector2(325, 0)], ["Railgun", Vector2(250, 100)], ["Torpedo", Vector2(350, 125)], ["Railgun", Vector2(600, 100)]]:
		game.buy(game.player, ship[0], ship[1])
	game.step()
	var before = game.launched.map(func(ship): return ship.shield)
	game.buy_passive(game.player, "Bulwark")
	while game.wave < 2:
		game.step()
	var after = game.launched.map(func(ship): return ship.shield)
	_report(before == [0.0, 0.0, 0.0, 25.0, 0.0] and after == [0.0, 0.0, 25.0, 50.0, 0.0], "Escort shield protects one ship behind each Bulwark", "%s, then %s" % [before, after])


func _test_actives() -> void:
	var game = CrossfireMatch.new()
	var side = game.player
	side.scrap = 1000
	for x in [100, 300, 500]:
		game.buy(side, "Railgun", Vector2(x, 0))
	var loaded = side.ships.map(func(ship): return game.load_active(side, ship))
	_report(loaded == [true, true, false] and side.scrap == 550, "at most two active upgrades per wave", "%s, %d scrap" % [loaded, side.scrap])
	game.unload_active(side, side.ships[1])
	game.sell(side, side.ships[0])
	_report(side.scrap == 800, "cancelling gives back the full price, also when the ship is sold", "%d scrap" % side.scrap)
	game.load_active(side, side.ships[0])
	game.step()
	var flying = game.launched[0]
	_report(flying.has_active and not side.ships[0].has_active and game.sim.use_active(flying, Vector2.UP) and not game.sim.use_active(flying, Vector2.UP), "an active upgrade works once, in one wave", "")

	# Piercing beam: straight ahead, everything on the line, and never beside it. Armor and shields count.
	var sim = CombatSim.new()
	sim.front_distance = 800.0
	var source = sim.add_ship(true, "Railgun", Vector2(375, 0))
	for ship in [["Railgun", Vector2(375, 0)], ["Bulwark", Vector2(400, 50)], ["Torpedo", Vector2(350, 80)], ["Railgun", Vector2(500, 0)]]:
		sim.add_ship(false, ship[0], ship[1])
	source.has_active = true
	sim.use_active(source, Vector2.UP)
	sim.step()
	var left = sim.ships.slice(1).map(func(ship): return [ship.hp, ship.shield])
	_report(left == [[20.0, 0.0], [120.0, 0.0], [45.0, 0.0], [80.0, 0.0]], "Piercing beam hits every enemy on its line", str(left))

	# Big torpedo: after 1 s, where the enemies are by then.
	sim = CombatSim.new()
	sim.front_distance = 500.0
	source = sim.add_ship(true, "Torpedo", Vector2(375, 0))
	source.weapons.clear()
	for x in [300, 450, 700]:
		sim.add_ship(false, "Railgun", Vector2(x, 0)).weapons.clear()
	source.has_active = true
	var aim = Vector2(0.0, -450.0)
	var expected = sim.active_targets(source, aim).size()
	sim.use_active(source, aim)
	var steps = 0
	while sim.explosions.is_empty() and steps < 200:
		sim.step()
		steps += 1
	left = sim.ships.slice(1).map(func(ship): return ship.hp)
	_report(expected == 2 and left == [0.0, 0.0, 80.0] and absi(steps - 60) <= 1, "Big torpedo explodes after 1 s", "%s after %d steps" % [left, steps])

	# Shield wave: allies in the cone only.
	sim = CombatSim.new()
	source = sim.add_ship(true, "Bulwark", Vector2(375, 0))
	for place in [Vector2(375, 200), Vector2(450, 150), Vector2(600, 0)]:
		sim.add_ship(true, "Railgun", place)
	source.has_active = true
	sim.use_active(source, Vector2.DOWN)
	sim.step()
	left = sim.ships.map(func(ship): return ship.shield)
	_report(left == [0.0, 40.0, 40.0, 0.0], "Shield wave protects the allies in its cone", str(left))


# It appears with the next wave, keeps its damage between waves, and pays the enemy when destroyed.
func _test_turret() -> void:
	var game = CrossfireMatch.new()
	game.enemy.scrap = 1000
	var refused = game.buy_turret(game.enemy, Vector2(375, -100)) == null and game.buy_turret(game.enemy, Vector2(375, -450)) == null
	var cancelled = game.buy_turret(game.enemy, Vector2(375, -300))
	game.cancel_turret(game.enemy, cancelled)
	_report(refused and game.enemy.scrap == 1000, "a turret has its own zone, and can be cancelled", "%d scrap" % game.enemy.scrap)
	var turret = game.buy_turret(game.enemy, Vector2(375, -300))
	var others = [game.buy_turret(game.enemy, Vector2(600, -300)), game.buy_turret(game.enemy, Vector2(100, -300))]
	game.cancel_turret(game.enemy, others[0])
	_report(others[1] == null, "at most two turrets", "")
	game.buy(game.player, "Bulwark", Vector2(500, 0)) # Only its volley reaches the turret.
	game.step()
	var hidden = not turret.is_seen
	_run(game, 24.0)
	var hp = [turret.ship.hp]
	_report(hidden and turret.is_seen and turret.ship.y == 300.0 and hp[0] == 270.0, "a turret stays in place and is seen from close", "%d HP left" % hp[0])

	# Sentries see each other too, when they stand far enough forward.
	var seen = []
	for depth in [-200, -400]:
		var other = CrossfireMatch.new()
		other.player.scrap = 1000
		other.enemy.scrap = 1000
		other.buy_turret(other.player, Vector2(375, depth))
		var hidden_turret = other.buy_turret(other.enemy, Vector2(375, -300))
		other.step()
		seen.append(hidden_turret.is_seen)
	_report(seen == [false, true], "a Sentry placed forward sees enemy Sentries", str(seen))

	_run(game, 26.0)
	_report(turret.ship.hp == hp[0], "a turret is not repaired", "%d HP" % turret.ship.hp)
	var scrap = game.player.scrap
	turret.ship.hp = 1.0
	while game.destroyed_turrets.is_empty() and game.time() < 49.0:
		game.step()
	_report(game.player.scrap == scrap + 75 and game.enemy.turrets.is_empty(), "destroying a turret pays 75 scrap", "+%d" % (game.player.scrap - scrap))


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
			_run(game, 24.9)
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
	while scouted_at == 0.0 and game.time() < 24.0:
		game.step()
		if game.player.has_scouted:
			scouted_at = snappedf(game.time(), 0.1)
	_report(before == 1 and scouted_at == 11.3 and game.known_ships(game.player).size() == 2, "a ship scouts the next wave after 11.3 s", "%d ship known, then %d, at %s s" % [before, game.known_ships(game.player).size(), scouted_at])
	_run(game, 25.5)
	_report(not game.player.has_scouted, "scouting ends with the next launch", "")


# Every opponent plays by the rules, all match long, and against every other.
func _test_opponents() -> void:
	var problems = []
	for a in CrossfireAI.STYLES:
		for b in CrossfireAI.STYLES:
			var game = CrossfireMatch.new()
			game.controllers = [CrossfireAI.new(true, CrossfireAI.STYLES[a], 1), CrossfireAI.new(false, CrossfireAI.STYLES[b], 2)]
			for wave in range(1, 21):
				game.run_to_end(wave)
				for side in [game.player, game.enemy]:
					var too_close = side.ships.any(func(ship): return not game.can_place(side, ship.place, ship))
					var outside = side.ships.any(func(ship): return Placement.snap(ship.place) != ship.place)
					if side.turrets.size() > CrossfireMatch.MAX_TURRETS or game.count_actives(side) > CrossfireMatch.MAX_ACTIVES:
						problems.append("turrets or active upgrades")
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
		while not game.is_wave_over():
			game.enemy.has_scouted = false
			game.step()
		game.enemy.has_scouted = false
		game.skip_to_launch()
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
				game.run_to_end(16)
			else:
				while game.wave < 16 and game.result == CrossfireMatch.Result.NONE:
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
	_report(game.result == CrossfireMatch.Result.DRAW and roundi(game.time()) == 600, "equal fleets draw after 24 waves", "%d waves" % game.wave)


func _report(passed: bool, title: String, details: String) -> void:
	total += 1
	if not passed:
		failures += 1
	print("%s  %s: %s" % ["ok  " if passed else "FAIL", title, details])
