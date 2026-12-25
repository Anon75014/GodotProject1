extends SceneTree
# Plays skirmishes between scripted opponents, without graphics. Run from the project folder:
#   godot --headless --path . --script res://Simulations/run_skirmishes.gd
#
# Checks that no simple plan always wins, and how hard each opponent is. Saves one CSV row per match:
#   test "plans"    every plan against every other one. Nobody has active weapons
#   other tests     a simulated player against each opponent. See PLAYER_TESTS: when it buys active weapons
#
# Options, after a "--":
#   --matches=6    matches per pair of plans (default 6)
#   --workers=8    Godot processes to run at once (default 8)
#   --upgrades     instead, one wave between two full fleets of the same ships, where one side has an upgrade
#   --fleets       instead, fights between fleets of 8 ships, to compare with the win matrix at 4

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const SkirmishMatch = preload("res://Scenes/Battle/skirmish_match.gd")
const SkirmishAI = preload("res://Scenes/Battle/skirmish_ai.gd")
const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")

const RESULTS_DIR := "res://Simulations/results/"
const MATCH_HEADER := "test,plan_a,plan_b,seed,result,waves,duration,base_a,base_b,ships_a,ships_b,scrap_a,scrap_b,base_a_half,base_b_half,actives,fleets"
const FLEET_HEADER := "fleet_a,fleet_b,seed,lost_a,lost_b"
const FLEET_SIZE := 8

# Simple plans, added to the opponents of the game to look for one that always wins.
const EXTRA_PLANS := {
	"Only Railguns": {"mix": {"Railgun": 1.0, "Torpedo": 0.0, "Bulwark": 0.0}, "counter": 0.0, "sells": false, "turrets": 1, "turret_at_fleet": 10},
	"Only Torpedo ships": {"mix": {"Railgun": 0.0, "Torpedo": 1.0, "Bulwark": 0.0}, "counter": 0.0, "sells": false, "turrets": 1, "turret_at_fleet": 10},
	"Only Bulwarks": {"mix": {"Railgun": 0.0, "Torpedo": 0.0, "Bulwark": 1.0}, "counter": 0.0, "sells": false, "turrets": 1, "turret_at_fleet": 10},
	"Never adapts": {"mix": {"Railgun": 0.33, "Torpedo": 0.33, "Bulwark": 0.33}, "counter": 0.0, "sells": false, "turrets": 1, "turret_at_fleet": 10}
}

# The fleets of the simulated player: those of three opponents, without Sentries.
const PLAYER_PLANS := ["Aggressor", "Defender", "Adapter"]
# The ships it wants before it loads two active weapons per wave. It then buys more ships with what is left.
const PLAYER_TESTS := {"ships only": -1, "weapons from 10 ships": 10, "weapons from 5 ships": 5}

# For --upgrades: what one side has and the other does not. Both have 4 Railguns, 3 Torpedo ships and 3 Bulwarks.
const PURCHASES := {
	"Nothing": {},
	"Long barrels": {"passives": ["Railgun"]},
	"Heavy warheads": {"passives": ["Torpedo"]},
	"Escort shield": {"passives": ["Bulwark"]},
	"The three passives": {"passives": ["Railgun", "Torpedo", "Bulwark"]},
	"2 Piercing beams": {"actives": "Railgun"},
	"2 Big torpedoes": {"actives": "Torpedo"},
	"2 Shield waves": {"actives": "Bulwark"},
	"1 Sentry": {"turrets": [375]},
	"2 Sentries": {"turrets": [225, 525]}
}
const UPGRADE_HEADER := "purchase,seed,lost,destroyed,damage_taken,damage_dealt,turret_hp"


func _initialize() -> void:
	var options := {"matches": 6, "workers": 8, "worker": -1, "fleets": 0, "upgrades": 0}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if not options.has(parts[0]):
			printerr("Unknown option: %s" % argument)
			quit(1)
			return
		options[parts[0]] = int(parts[1]) if parts.size() > 1 else 1
	if options["worker"] >= 0:
		_run_share(options)
	else:
		_run_all(options)
	quit()


func _run_all(options: Dictionary) -> void:
	var processes := []
	for worker in range(options["workers"]):
		var arguments := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://Simulations/run_skirmishes.gd", "--", "--worker=%d" % worker]
		for option in ["matches", "workers", "fleets", "upgrades"]:
			arguments.append("--%s=%d" % [option, options[option]])
		processes.append(OS.create_process(OS.get_executable_path(), arguments))
	while processes.any(func(id): return OS.is_process_running(id)):
		OS.delay_msec(100)

	var file := FileAccess.open(_path(options), FileAccess.WRITE)
	file.store_line(FLEET_HEADER if options["fleets"] else (UPGRADE_HEADER if options["upgrades"] else MATCH_HEADER))
	for worker in range(options["workers"]):
		var share_path := _share_path(options, worker)
		var share := FileAccess.get_file_as_string(share_path)
		if not share.ends_with("end\n"):
			printerr("Worker %d did not finish" % worker)
		file.store_string(share.trim_suffix("end\n"))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(share_path))
	print("Saved %s" % _path(options))


func _run_share(options: Dictionary) -> void:
	var file := FileAccess.open(_share_path(options, options["worker"]), FileAccess.WRITE)
	var jobs := _fleet_jobs() if options["fleets"] else (_upgrade_jobs() if options["upgrades"] else _match_jobs(options["matches"]))
	for i in range(options["worker"], jobs.size(), options["workers"]):
		file.store_line(_fight(jobs[i]) if options["fleets"] else _try_upgrade(jobs[i]) if options["upgrades"] else _play(jobs[i], _plans()))
	file.store_line("end")


func _path(options: Dictionary) -> String:
	if options["upgrades"]:
		return RESULTS_DIR + "skirmish_upgrades.csv"
	return RESULTS_DIR + ("skirmish_fleets.csv" if options["fleets"] else "skirmish_matches.csv")


# Each kind of simulation has its own files, so that they can run at the same time.
func _share_path(options: Dictionary, worker: int) -> String:
	return "%s_%d.tmp" % [_path(options).trim_suffix(".csv"), worker]


func _plans() -> Dictionary:
	var plans := SkirmishAI.STYLES.duplicate()
	plans.merge(EXTRA_PLANS)
	return plans


# [test, plan, plan, seed]. A plan also plays itself, to see how often equal opponents draw.
func _match_jobs(matches: int) -> Array:
	var jobs := []
	var names := _plans().keys()
	for i in range(matches):
		for a in range(names.size()):
			for b in range(a, names.size()):
				jobs.append(["plans", names[a], names[b], i])
	for i in range(matches + 2):
		for plan in PLAYER_PLANS:
			for opponent in SkirmishAI.STYLES:
				for test in PLAYER_TESTS:
					jobs.append([test, plan, opponent, i])
	return jobs


func _play(job: Array, plans: Dictionary) -> String:
	var game := SkirmishMatch.new()
	var plan: Dictionary = plans[job[1]].duplicate()
	if job[0] != "plans":
		plan["turrets"] = 0
		plan["actives"] = SkirmishMatch.MAX_ACTIVES if PLAYER_TESTS[job[0]] >= 0 else 0
		plan["actives_at_fleet"] = PLAYER_TESTS[job[0]]
	game.controllers = [SkirmishAI.new(true, plan, job[3] * 2), SkirmishAI.new(false, plans[job[2]], (job[3] * 2) + 1)]
	var early := []
	var actives := [] # Bought for each wave.
	var fleets := [] # Ships in each wave.
	while game.result == SkirmishMatch.Result.NONE:
		game.run_to_end(game.wave + 1)
		if game.result == SkirmishMatch.Result.NONE:
			actives.append(game.launched.filter(func(ship): return ship.has_active).size())
			fleets.append(game.player.last_wave.size())
			if game.wave == 6: # Base HP after 5 waves, to see how often the side ahead goes on to win.
				early = [game.player.base_hp, game.enemy.base_hp]
	if early.is_empty():
		early = [game.player.base_hp, game.enemy.base_hp]
	return "%s,%s,%s,%d,%s,%d,%.1f,%.1f,%.1f,%d,%d,%d,%d,%.1f,%.1f,%s,%s" % [
		job[0], job[1], job[2], job[3], ["", "a", "b", "draw"][game.result], game.wave, game.time(),
		maxf(game.player.base_hp, 0.0), maxf(game.enemy.base_hp, 0.0),
		game.player.ships.size(), game.enemy.ships.size(), game.player.scrap, game.enemy.scrap, early[0], early[1], "/".join(actives.map(str)), "/".join(fleets.map(str))
	]


# The 15 fleets of the win matrix, with every ship doubled, placed by the scripted opponent.
func _fleet_jobs() -> Array:
	var fleets := []
	for railguns in range(5):
		for torpedoes in range(5 - railguns):
			fleets.append([railguns * 2, torpedoes * 2, FLEET_SIZE - ((railguns + torpedoes) * 2)])
	var jobs := []
	for i in range(20):
		for a in range(fleets.size()):
			for b in range(a + 1, fleets.size()):
				jobs.append([fleets[a], fleets[b], i])
	return jobs


func _fight(job: Array) -> String:
	var game := SkirmishMatch.new()
	for side in [game.player, game.enemy]:
		side.scrap = FLEET_SIZE * SkirmishMatch.SHIP_COST
		var fleet: Array = job[0] if side.is_player else job[1]
		var ai := SkirmishAI.new(side.is_player, SkirmishAI.STYLES["Adapter"], (job[2] * 2) + int(side.is_player))
		for i in [2, 1, 0]: # Bulwarks first, as they need the front.
			for n in range(fleet[i]):
				ai._buy(game, side, PrototypeShipData.SHIP_TYPE_ORDER[i])
	var sim := CombatSim.new()
	for side in [game.player, game.enemy]:
		for ship in side.ships:
			sim.add_ship(side.is_player, ship.type, ship.place)
	sim.run_to_end()
	var lost := [0, 0]
	for ship in sim.ships:
		if not ship.alive:
			lost[0 if ship.is_player else 1] += 1
	var fleet_name := func(fleet): return "%dR%dT%dB" % fleet
	return "%s,%s,%d,%d,%d" % [fleet_name.call(job[0]), fleet_name.call(job[1]), job[2], lost[0], lost[1]]


func _upgrade_jobs() -> Array:
	var jobs := []
	for i in range(80):
		for purchase in PURCHASES:
			jobs.append([purchase, i])
	return jobs


# Both formations change with each seed, and are the same for every purchase.
func _try_upgrade(job: Array) -> String:
	var game := SkirmishMatch.new()
	var purchase: Dictionary = PURCHASES[job[0]]
	var gunners := []
	for side in [game.player, game.enemy]:
		side.scrap = 100000
		var ai := SkirmishAI.new(side.is_player, SkirmishAI.STYLES["Adapter"], (job[1] * 2) + int(side.is_player))
		if side.is_player:
			for type in purchase.get("passives", []):
				game.buy_passive(side, type)
		for type in ["Bulwark", "Bulwark", "Bulwark", "Torpedo", "Torpedo", "Torpedo", "Railgun", "Railgun", "Railgun", "Railgun"]:
			ai._buy(game, side, type)
		gunners.append(ai)
	gunners[0]._form_escorts(game, game.player)
	for ship in game.player.ships:
		if ship.type == purchase.get("actives", ""):
			game.load_active(game.player, ship)
	for x in purchase.get("turrets", []):
		game.buy_turret(game.player, Vector2(x, -300))
	game.step()
	var launched := game.launched.filter(func(ship): return ship.type != "Turret")
	var turrets := game.launched.filter(func(ship): return ship.type == "Turret")
	for ai in gunners: # They only aim: no more shopping.
		ai._shopped_wave = 1
		ai._scouted_wave = 1
	game.controllers = gunners
	game.run_to_end(2)
	var count_lost := func(is_player): return launched.filter(func(ship): return ship.is_player == is_player and not ship.alive).size()
	var turret_hp := 0.0
	for turret in turrets:
		turret_hp += maxf(turret.hp, 0.0) / turrets.size()
	return "%s,%d,%d,%d,%.1f,%.1f,%.0f" % [job[0], job[1], count_lost.call(true), count_lost.call(false), SkirmishMatch.BASE_HP - game.player.base_hp, SkirmishMatch.BASE_HP - game.enemy.base_hp, turret_hp]
