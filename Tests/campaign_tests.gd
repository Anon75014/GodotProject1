extends SceneTree
# Automated tests for the campaign map of docs/CAMPAIGN.md. Run from the project folder:
#   godot --headless --path . --script res://Tests/campaign_tests.gd
# The exit code is 0 when everything passes, 1 otherwise.

const CampaignMap = preload("res://Scenes/Campaign/campaign_map.gd")
const Sight = CampaignMap.Sight

var failures := 0
var total := 0


func _initialize() -> void:
	_test_neighbors()
	_test_start()
	_test_fog()
	_test_attacks()
	_test_end()
	print("%d of %d passed" % [total - failures, total])
	quit(1 if failures > 0 else 0)


# Borders go both ways, nobody borders itself, and every territory can be reached.
func _test_neighbors() -> void:
	var map = CampaignMap.new()
	var both_ways = true
	for territory in map.territories:
		for neighbor in map.neighbors_of(territory):
			both_ways = both_ways and neighbor != territory and territory.id in neighbor.neighbors
	_check("Borders go both ways", both_ways)
	var reached = [map.territories[0]]
	for territory in reached: # Grows while it is read.
		for neighbor in map.neighbors_of(territory):
			if neighbor not in reached:
				reached.append(neighbor)
	_check("Every territory can be reached", reached.size() == map.territories.size())
	# A skirmish shows the stations of both sides: they must differ.
	_check("Neighbors have different stations", map.territories.all(func(territory):
		return map.neighbors_of(territory).all(func(neighbor): return neighbor.station != territory.station)))


# Each faction starts with 4 territories in one unbroken piece.
func _test_start() -> void:
	var map = CampaignMap.new()
	_check("8 territories", map.territories.size() == 8)
	for faction in CampaignMap.FACTIONS:
		var held = map.held_by(faction)
		var reached = [held[0]]
		for territory in reached:
			for neighbor in map.neighbors_of(territory):
				if neighbor.owner == faction and neighbor not in reached:
					reached.append(neighbor)
		_check("%s starts with 4 territories in one piece" % faction, held.size() == 4 and reached.size() == 4)


func _test_fog() -> void:
	for faction in CampaignMap.FACTIONS:
		var map = CampaignMap.new(faction)
		var seen = map.territories.map(func(territory): return map.sight(territory))
		_check("%s sees its 4 territories and its 2 neighbors" % faction,
			seen.count(Sight.OWN) == 4 and seen.count(Sight.BORDER) == 2 and seen.count(Sight.HIDDEN) == 2)
	var undecided = CampaignMap.new()
	_check("Before choosing a faction, the player holds nothing", undecided.held_by(undecided.player_faction).is_empty())
	# The faction decides which part of the ring is the player's, and which part is hidden.
	var views = CampaignMap.FACTIONS.keys().map(func(faction): return CampaignMap.new(faction))
	_check("The choice decides which part of the ring is the player's", range(8).all(func(id):
		var seen = views.map(func(view): return view.sight(view.territories[id]))
		return seen.count(Sight.OWN) == 1))
	# Taking a territory shows the next one.
	var map = CampaignMap.new("Junta")
	var hidden_before = map.sight(map.territories[4]) == Sight.HIDDEN
	map.territories[3].owner = "Junta"
	_check("Taking a territory shows the one behind it",
		hidden_before and map.sight(map.territories[3]) == Sight.OWN and map.sight(map.territories[4]) == Sight.BORDER)


func _test_attacks() -> void:
	var map = CampaignMap.new("Junta")
	var targets = map.territories.filter(func(territory): return not map.attack_origins(territory).is_empty())
	_check("Only the 2 enemy territories on the border can be attacked",
		targets.map(func(territory): return territory.id) == [3, 6])
	_check("An attack comes from the neighbor", map.attack_origins(map.territories[3]) == [map.territories[2]])

	map.finish_attack(map.territories[2], map.territories[3], "")
	_check("After a draw, nothing changes", map.territories[2].owner == "Junta" and map.territories[3].owner == "Baraza")
	map.finish_attack(map.territories[2], map.territories[3], "Junta")
	_check("If the attacker wins, it takes the territory", map.held_by("Junta").size() == 5 and map.territories[3].owner == "Junta")
	map.finish_attack(map.territories[7], map.territories[6], "Baraza")
	_check("If the defender wins, it takes the territory the attack came from",
		map.held_by("Junta").size() == 4 and map.territories[7].owner == "Baraza")


# Attacking until the end, always winning or always losing.
func _test_end() -> void:
	for winner in ["Junta", "Baraza"]:
		var map = CampaignMap.new("Junta")
		var fights = 0
		var last_origins = 0
		while not map.is_over() and fights < 20:
			var target = map.territories.filter(func(territory): return not map.attack_origins(territory).is_empty())[0]
			last_origins = map.attack_origins(target).size()
			map.finish_attack(map.attack_origins(target)[0], target, winner)
			fights += 1
		_check("The campaign ends after 4 fights won by %s" % winner, fights == 4 and map.held_by(winner).size() == 8)
		if winner == "Junta":
			_check("The last territory can be attacked from both sides", last_origins == 2)


func _check(description: String, passed: bool) -> void:
	total += 1
	if not passed:
		failures += 1
	print("%s  %s" % ["pass" if passed else "FAIL", description])
