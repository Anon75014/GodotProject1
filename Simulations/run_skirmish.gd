extends SceneTree
# Tries proposed skirmish rules, which the game does not have yet. Run from the project folder:
#   godot --headless --path . --script res://Simulations/run_skirmish.gd
#
# The fleet limit grows with each wave, income rises with each wave and does not depend on ships, only the
# player has active weapons, and nobody has passive upgrades. Combat, waves and base damage are the game's.
#
# Saves one CSV row per wave. Matches run until a base has taken 300 damage, with every hit saved, so that
# any smaller base HP can be read from the same file: base HP changes nothing before the end.
#
# Options, after a "--":
#   --set=income   which matches to play, see _match_jobs()
#   --matches=6    matches for each player fleet, opponent and variant
#   --workers=4    Godot processes to run at once
#   --worth        instead, one wave at each fleet size, to compare an active weapon with one more ship

const CrossfireMatch = preload("res://Scenes/Battle/crossfire_match.gd")
const CrossfireAI = preload("res://Scenes/Battle/crossfire_ai.gd")

const RESULTS_DIR := "res://Simulations/results/"
const LONGEST_BASE_HP := 300.0
const FLEET_LIMITS := [2, 3, 4, 6, 8, 10]
const MATCH_HEADER := "variant,plan,pick,cost,fleet,opponent,seed,wave,ships_a,ships_b,scrap_a,scrap_b,actives,fired,fight,hits"
const WORTH_HEADER := "size,purchase,seed,lost,destroyed,damage_taken,damage_dealt"

# start: starting scrap. first: income of the first fight. rise: added after each later one.
const INCOMES := {
	"100 +20": {"start": 300, "first": 100, "rise": 20},
	"120 +20": {"start": 300, "first": 120, "rise": 20},
	"140 +20": {"start": 300, "first": 140, "rise": 20},
	"160 +10": {"start": 300, "first": 160, "rise": 10},
	"180 fixed": {"start": 300, "first": 180, "rise": 0}
}

# Prices that follow what each active weapon is worth in one wave: Railgun, Torpedo ship, Bulwark.
const DIFFERENT_COSTS := [100, 150, 75]
const MAIN_INCOME := "160 +10"

# When the simulated player buys active weapons:
#   Never
#   Spare           only with scrap that no ship needs until the fleet is full
#   After ships     up to 2 per wave, once this wave's ships are bought, even if it delays a later ship
#   1 before ships  1 per wave, bought before new ships
#   2 before ships  2 per wave, bought before new ships
const PLANS := ["Never", "Spare", "After ships", "1 before ships", "2 before ships"]


class Skirmish extends CrossfireMatch:
	var rules: Dictionary
	var costs: Dictionary # Price of an active weapon, by ship type.
	var second_cost := 1 # The second one in the same wave costs this many times its price.
	var fired := 0

	func _init(with_rules: Dictionary, with_costs: Dictionary) -> void:
		super()
		rules = with_rules
		costs = with_costs
		for side in [player, enemy]:
			side.base_hp = LONGEST_BASE_HP
			side.scrap = rules["start"]

	func fleet_limit(for_wave: int) -> int:
		return FLEET_LIMITS[clampi(for_wave - 1, 0, FLEET_LIMITS.size() - 1)]

	func income_after(for_wave: int) -> int:
		return rules["first"] + (rules["rise"] * (for_wave - 1))

	# What must stay in the bank now so that every later wave can reach its fleet limit.
	func scrap_needed(side: Fleet) -> int:
		var most := 0
		var received := 0
		for next in range(wave + 2, FLEET_LIMITS.size() + 1):
			received += income_after(next - 1)
			most = maxi(most, ((fleet_limit(next) - side.ships.size()) * SHIP_COST) - received)
		return most

	func can_buy_ship(side: Fleet) -> bool:
		return side.scrap >= SHIP_COST and side.ships.size() < fleet_limit(wave + 1)

	func active_price(side: Fleet, type: String) -> int:
		return costs[type] * (second_cost if count_actives(side) > 0 else 1)

	func can_load_active(side: Fleet, ship: OwnedShip) -> bool:
		return side.is_player and side.scrap >= active_price(side, ship.type) and not ship.has_active and count_actives(side) < MAX_ACTIVES

	func load_active(side: Fleet, ship: OwnedShip) -> bool:
		if not can_load_active(side, ship):
			return false
		side.scrap -= active_price(side, ship.type)
		ship.has_active = true
		return true

	func unload_active(side: Fleet, ship: OwnedShip) -> void:
		if ship.has_active:
			ship.has_active = false
			side.scrap += active_price(side, ship.type)

	func step() -> void:
		var paid := _paid_wave
		super()
		fired += sim.active_shots.size()
		if _paid_wave > paid: # Replaces the income that the game has just paid.
			for side in [player, enemy]:
				side.scrap += income_after(wave) - BASE_INCOME - (SHIP_INCOME * side.last_wave.size())


class Shopper extends CrossfireAI:
	var plan := "Never"
	var pick := "Any" # Or the only ship type whose active weapon it buys.

	func _shop(game, side) -> void:
		var wanted := wanted_shares(_seen)
		var limit: int = game.fleet_limit(game.wave + 1)
		var reserve := 0
		if plan.ends_with("before ships"):
			reserve = int(plan[0]) * (game.costs.values().max() if pick == "Any" else game.costs[pick])
		while side.ships.size() < limit:
			if not side.ships.is_empty() and side.scrap - game.SHIP_COST < reserve:
				break
			if not _buy(game, side, _most_missing(side.ships, wanted)):
				break
		if style["sells"] and side.scrap >= reserve + game.SHIP_COST - roundi(game.SHIP_COST * game.REFUND):
			_replace(game, side, wanted)
		while side.ships.size() >= game.MAX_SHIPS and _turrets_bought < style["turrets"]:
			if not _buy_turret(game, side):
				break
		if game.is_wave_over(): # Not while scouting: the income of this fight is not paid yet.
			_buy_actives(game, side, limit)

	func _buy_actives(game, side, limit: int) -> void:
		if plan == "Never" or (plan == "Spare" and side.ships.size() < limit):
			return
		var keep: int = game.scrap_needed(side) if plan == "Spare" else 0
		var most := 1 if plan == "1 before ships" else 2
		while game.count_actives(side) < most:
			var free: Array = side.ships.filter(func(ship): return (pick == "Any" or ship.type == pick) and game.can_load_active(side, ship) and side.scrap - game.active_price(side, ship.type) >= keep)
			if free.is_empty():
				return
			game.load_active(side, free[random.randi_range(0, free.size() - 1)])


func _initialize() -> void:
	var options := {"set": "income", "matches": 6, "workers": 4, "worker": -1, "worth": 0}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if not options.has(parts[0]):
			printerr("Unknown option: %s" % argument)
			quit(1)
			return
		if parts[0] == "set":
			options["set"] = parts[1]
		else:
			options[parts[0]] = int(parts[1]) if parts.size() > 1 else 1
	if options["worker"] >= 0:
		_run_share(options)
	else:
		_run_all(options)
	quit()


func _run_all(options: Dictionary) -> void:
	var processes := []
	for worker in range(options["workers"]):
		var arguments := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://Simulations/run_skirmish.gd", "--", "--worker=%d" % worker]
		for option in ["set", "matches", "workers", "worth"]:
			arguments.append("--%s=%s" % [option, options[option]])
		processes.append(OS.create_process(OS.get_executable_path(), arguments))
	while processes.any(func(id): return OS.is_process_running(id)):
		OS.delay_msec(100)
	var file := FileAccess.open(_path(options), FileAccess.WRITE)
	file.store_line(WORTH_HEADER if options["worth"] else MATCH_HEADER)
	for worker in range(options["workers"]):
		var share_path := "%s_%d.tmp" % [_path(options), worker]
		var share := FileAccess.get_file_as_string(share_path)
		if not share.ends_with("end\n"):
			printerr("Worker %d did not finish" % worker)
		file.store_string(share.trim_suffix("end\n"))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(share_path))
	print("Saved %s" % _path(options))


func _run_share(options: Dictionary) -> void:
	var file := FileAccess.open("%s_%d.tmp" % [_path(options), options["worker"]], FileAccess.WRITE)
	var jobs := _worth_jobs(options["matches"]) if options["worth"] else _match_jobs(options["set"], options["matches"])
	for i in range(options["worker"], jobs.size(), options["workers"]):
		file.store_string(_try_one_wave(jobs[i]) if options["worth"] else _play(jobs[i]))
	file.store_line("end")


func _path(options: Dictionary) -> String:
	return RESULTS_DIR + ("skirmish_worth.csv" if options["worth"] else "skirmish_%s.csv" % options["set"])


# [income, plan, pick, costs, fleet, opponent, seed]. The simulated player has the fleet of one of the three
# opponents, without Sentries. The opponent keeps its own Sentries.
func _match_jobs(set_name: String, matches: int) -> Array:
	var variants := [] # [income, plan, pick, costs]
	match set_name:
		"income":
			variants.append(["100 +20", "Never", "Any", [100, 100, 100]])
			for income in INCOMES:
				for plan in ["Spare", "After ships", "1 before ships"]:
					variants.append([income, plan, "Any", [100, 100, 100]])
		"costs":
			for cost in [50, 75, 100, 125, 150, 200]:
				for plan in ["Spare", "After ships"]:
					variants.append([MAIN_INCOME, plan, "Any", [cost, cost, cost]])
			variants.append([MAIN_INCOME, "1 before ships", "Any", [50, 50, 50]])
			for plan in ["Spare", "After ships"]:
				variants.append([MAIN_INCOME, plan, "Any", DIFFERENT_COSTS])
		"types":
			for costs in [[100, 100, 100], DIFFERENT_COSTS]:
				for type in ["Railgun", "Torpedo", "Bulwark"]:
					variants.append([MAIN_INCOME, "Spare", type, costs])
		"second": # A fourth number: how many times its price the second weapon of a wave costs.
			for costs in [[75, 75, 75, 2], [75, 100, 50, 2]]:
				for pick in ["Any", "Torpedo"]:
					variants.append([MAIN_INCOME, "Spare", pick, costs])
	var jobs := []
	for i in range(matches):
		for fleet in CrossfireAI.STYLES:
			for opponent in CrossfireAI.STYLES:
				for variant in variants:
					jobs.append(variant + [fleet, opponent, i])
	return jobs


func _play(job: Array) -> String:
	var game := Skirmish.new(INCOMES[job[0]], {"Railgun": job[3][0], "Torpedo": job[3][1], "Bulwark": job[3][2]})
	if job[3].size() > 3:
		game.second_cost = job[3][3]
	var style: Dictionary = CrossfireAI.STYLES[job[4]].duplicate()
	style["turrets"] = 0
	var shopper := Shopper.new(true, style, job[6] * 2)
	shopper.plan = job[1]
	shopper.pick = job[2]
	game.controllers = [shopper, Shopper.new(false, CrossfireAI.STYLES[job[5]], (job[6] * 2) + 1)]
	var rows := ""
	var name := "%s,%s,%s,%s,%s,%s,%d" % [str(job[0]).replace(",", ""), job[1], job[2], "/".join(job[3].map(str)), job[4], job[5], job[6]]
	while game.result == CrossfireMatch.Result.NONE:
		# The wave has just launched: what was bought is known, and nobody has shopped since.
		game.run_to_end(game.wave + 1)
		if game.result != CrossfireMatch.Result.NONE:
			break
		var loaded := game.launched.filter(func(ship): return ship.has_active).map(func(ship): return ship.type)
		var row := [game.wave, game.player.ships.size(), game.enemy.ships.size(), game.player.scrap, game.enemy.scrap, "+".join(loaded)]
		var start := game.time()
		var hits := []
		game.fired = 0
		while game.result == CrossfireMatch.Result.NONE and not game.is_wave_over():
			game._advance()
			for hit in game.base_hits:
				hits.append("%s:%.2f:%.3f" % ["a" if hit.ship.is_player else "b", game.time() - start, hit.damage])
			game.base_hits = []
		rows += "%s,%s,%d,%.1f,%s\n" % [name, ",".join(row.map(str)), game.fired, game.time() - start, " ".join(hits)]
	return rows


# --- One wave ---

func _worth_jobs(matches: int) -> Array:
	var jobs := []
	for i in range(matches):
		for size in FLEET_LIMITS:
			for purchase in ["Nothing", "1 ship less", "Railgun", "Torpedo", "Bulwark"]:
				jobs.append([size, purchase, i])
	return jobs


# Both sides have the same ships in different formations. The same seed gives the same formations.
func _try_one_wave(job: Array) -> String:
	var game := Skirmish.new(INCOMES[MAIN_INCOME], {"Railgun": 0, "Torpedo": 0, "Bulwark": 0})
	game.wave = FLEET_LIMITS.size() # No fleet limit.
	var random := RandomNumberGenerator.new()
	random.seed = job[2]
	var types := ["Bulwark", "Torpedo", "Railgun"]
	var first := random.randi_range(0, 2)
	var gunners := []
	for side in [game.player, game.enemy]:
		side.scrap = 100000
		var ai := Shopper.new(side.is_player, CrossfireAI.STYLES["Adapter"], (job[2] * 2) + int(side.is_player))
		for n in range(job[0] - (1 if side.is_player and job[1] == "1 ship less" else 0)):
			ai._buy(game, side, types[(first + n) % 3])
		gunners.append(ai)
	for ship in game.player.ships:
		if ship.type == job[1] and game.count_actives(game.player) == 0:
			game.load_active(game.player, ship)
	if job[1] in types and game.count_actives(game.player) == 0:
		return "" # This fleet of 2 does not have that ship.
	game.step()
	var launched := game.launched.duplicate()
	for ai in gunners: # They only aim: no more shopping.
		ai._shopped_wave = game.wave
		ai._scouted_wave = game.wave
	game.controllers = gunners
	while game.result == CrossfireMatch.Result.NONE and not game.is_wave_over():
		game._advance()
	var count_lost := func(is_player): return launched.filter(func(ship): return ship.is_player == is_player and not ship.alive).size()
	return "%d,%s,%d,%d,%d,%.2f,%.2f\n" % [job[0], job[1], job[2], count_lost.call(true), count_lost.call(false), LONGEST_BASE_HP - game.player.base_hp, LONGEST_BASE_HP - game.enemy.base_hp]
