class_name PrototypeShipData
extends RefCounted

# Debug setting: multiplies every speed and divides every reload, in the game and in simulations.
# 1 means the values below. Try 0.75, 1 and 1.25.
const BATTLE_PACE := 1.0

# Every ship flies at this speed (units/s), so each fleet keeps its formation.
const SHIP_SPEED := 80.0

# Weapon types: "gun" hits instantly, "torpedo" flies to its target then explodes, "volley" hits
# each enemy once when passing it. "reach" is the sideways distance, center to center.
# A gun with "rear": true fires at enemies behind the ship. "look" only matters for display.
# "priority" is the ship type its weapons target first, when one is in range.
# "shield" absorbs damage before HP. The hit that breaks it is fully absorbed, and it does not recharge.
# "explosives" adds to the damage a ship does to a base in a skirmish.
# "speed" replaces SHIP_SPEED.
# "shield_multiplier" on a weapon: how much of its damage counts against shields (1 if not given).
const SHIP_STATS := {
	"Railgun": {
		"hp": 80.0,
		"explosives": 45.0, # The charge of its gun.
		"priority": "Torpedo",
		"weapons": [
			{"type": "gun", "look": "beam", "damage": 45.0, "shield_multiplier": 2.0, "reload": 1.4, "shape": {"type": "cone", "angle": 30.0, "range": 650.0}},
			{"type": "gun", "look": "bullet", "damage": 10.0, "reload": 1.0, "minor": true, "shape": {"type": "side_rear", "angle": 30.0, "range": 250.0}}
		],
		"player_texture": "res://Assets/Kla'ed/Base/PNGs/Kla'ed - Battlecruiser - Base.png",
		"enemy_texture": "res://Assets/Nautolan/Designs - Base/PNGs/Nautolan Ship - Battlecruiser - Base.png",
		"icon": "res://Assets/Kla'ed/Base/PNGs/Kla'ed - Battlecruiser - Base.png",
		"scale": Vector2(0.75, 0.75),
		"hp_arc_radius": 42.0,
		"tint": Color(0.75, 0.9, 1.0, 1.0)
	},
	"Torpedo": {
		"hp": 45.0,
		"explosives": 115.0, # One torpedo: direct hit and blast.
		"shield": 25.0,
		"priority": "Bulwark",
		"weapons": [
			{"type": "torpedo", "look": "torpedo", "damage": 75.0, "shield_multiplier": 0.5, "reload": 1.1, "shape": {"type": "circle", "radius": 200.0}, "ignores_front_armor": true, "speed": 400.0, "splash_damage": 40.0, "splash_radius": 120.0}
		],
		"player_texture": "res://Assets/Kla'ed/Base/PNGs/Kla'ed - Torpedo Ship - Base.png",
		"enemy_texture": "res://Assets/Nautolan/Designs - Base/PNGs/Nautolan Ship - Torpedo Ship.png",
		"icon": "res://Assets/Kla'ed/Base/PNGs/Kla'ed - Torpedo Ship - Base.png",
		"scale": Vector2(1.0, 1.0),
		"hp_arc_radius": 27.0,
		"tint": Color(1.0, 0.78, 0.75, 1.0)
	},
	"Bulwark": {
		"hp": 150.0,
		"priority": "Railgun",
		"front_armor_multiplier": 0.5,
		"weapons": [
			{"type": "gun", "look": "bullet", "damage": 5.0, "reload": 1.0, "minor": true, "shape": {"type": "line", "half_width": 50.0, "range": 900.0}},
			{"type": "volley", "look": "wave", "damage": 80.0, "shape": {"type": "broadside", "angle": 30.0, "range": 175.0}, "ignores_front_armor": true}
		],
		"player_texture": "res://Assets/Kla'ed/Base/PNGs/Kla'ed - Dreadnought - Base.png",
		"enemy_texture": "res://Assets/Nautolan/Designs - Base/PNGs/Nautolan Ship - Dreadnought - Base.png",
		"icon": "res://Assets/Kla'ed/Base/PNGs/Kla'ed - Dreadnought - Base.png",
		"scale": Vector2(0.75, 0.75),
		"hp_arc_radius": 42.0,
		"tint": Color(0.85, 1.0, 0.85, 1.0)
	},
	# Skirmishes only. It never moves, and stays until destroyed.
	"Turret": {
		"hp": 350.0,
		"speed": 0.0,
		"weapons": [
			{"type": "gun", "look": "bullet", "damage": 15.0, "reload": 1.0, "shape": {"type": "around", "range": 250.0}}
		],
		"player_texture": "res://Assets/Kla'ed/Base/PNGs/Kla'ed - Frigate - Base.png",
		"enemy_texture": "res://Assets/Nautolan/Designs - Base/PNGs/Nautolan Ship - Frigate - Base.png",
		"scale": Vector2(1.3, 1.3),
		"hp_arc_radius": 42.0,
		"tint": Color(1.0, 0.95, 0.7, 1.0)
	}
}

# Campaign upgrades for a whole ship type, for the rest of the match. Not sold in skirmishes.
# "weapon": changes to its first weapon. "escort_shield": given at launch to the nearest ship
# at most "escort_distance" behind.
const PASSIVES := {
	"Railgun": {
		"name": "Long barrels",
		"text": "Its main gun reaches\n700 units instead of 650",
		"weapon": {"shape": {"type": "cone", "angle": 30.0, "range": 700.0}}
	},
	"Torpedo": {
		"name": "Heavy warheads",
		"text": "Its explosions are wider:\n160 units instead of 120",
		"weapon": {"splash_radius": 160.0}
	},
	"Bulwark": {
		"name": "Escort shield",
		"text": "Gives a 25 shield to the\nnearest ship right behind it",
		"escort_shield": 25.0,
		"escort_distance": 150.0
	}
}

# Active weapons: for one ship, used once in the next wave. The player aims them.
#   line     every enemy on a line starting at the ship: half_width, range, angle (either side of ahead)
#   circle   an explosion around the chosen point:       radius, range, delay
#   shield   every ally in a cone in any direction:      angle (either side), range, shield
const ACTIVES := {
	"Railgun": {
		"name": "Piercing beam",
		"text": "Line, 900 units long:\n60 damage to every enemy on it",
		"shape": "line", "half_width": 40.0, "range": 900.0, "angle": 60.0,
		"weapon": {"type": "gun", "look": "pierce", "damage": 60.0, "shield_multiplier": 2.0, "shape": {}}
	},
	"Torpedo": {
		"name": "Big torpedo",
		"text": "Circle, up to 500 units away:\n80 damage after 1 s",
		"shape": "circle", "radius": 150.0, "range": 500.0, "delay": 1.0,
		"weapon": {"type": "torpedo", "look": "torpedo", "damage": 80.0, "shield_multiplier": 0.5, "shape": {}, "ignores_front_armor": true, "splash_damage": 80.0, "splash_radius": 150.0}
	},
	"Bulwark": {
		"name": "Shield wave",
		"text": "Cone, any direction:\n40 shield to every ally in it",
		"shape": "shield", "angle": 45.0, "range": 300.0, "shield": 40.0
	}
}

const INVENTORY_DEFAULT := []

# Display only. Frame ranges are [first, last] in the weapon sheet; frame 0 is idle.
const SHIP_ANIMATIONS := {
	"Railgun": {
		"player": {
			"weapon_sheet": "res://Assets/Kla'ed/Weapons/PNGs/Kla'ed - Battlecruiser - Weapons.png",
			"charge": [1, 2],
			"release": [3, 6],
			"destruction_sheet": "res://Assets/Kla'ed/Destruction/PNGs/Kla'ed - Battlecruiser - Destruction.png",
			"destruction_start": 4
		},
		"enemy": {
			"weapon_sheet": "res://Assets/Nautolan/Weapons/PNGs/Nautolan Ship - Battlecruiser - Weapons.png",
			"charge": [0, 6],
			"release": [7, 8],
			"destruction_sheet": "res://Assets/Nautolan/Destruction/PNGs/Nautolan Ship - Battlecruiser.png",
			"destruction_start": 3
		}
	},
	"Torpedo": {
		"player": {
			"weapon_sheet": "res://Assets/Kla'ed/Weapons/PNGs/Kla'ed - Torpedo Ship - Weapons.png",
			"launch_frames": [4, 6, 8, 10, 12, 14],
			"shield_sheet": "res://Assets/Kla'ed/Shield/PNGs/Kla'ed - Torpedo Ship - Shield.png",
			"shield_unfold": [1, 8],
			"destruction_sheet": "res://Assets/Kla'ed/Destruction/PNGs/Kla'ed - Torpedo Ship - Destruction.png",
			"destruction_start": 2
		},
		"enemy": {
			"weapon_sheet": "res://Assets/Nautolan/Weapons/PNGs/Nautolan Ship - Torpedo Ship - Weapons.png",
			"launch_frames": [3, 5, 7, 9, 12, 14],
			"shield_sheet": "res://Assets/Nautolan/Shields/PNGs/Nautolan Ship - Torpedo Ship - Shield.png",
			"shield_unfold": [1, 6],
			"destruction_sheet": "res://Assets/Nautolan/Destruction/PNGs/Nautolan Ship - Torpedo Ship.png",
			"destruction_start": 1
		}
	},
	"Bulwark": {
		"player": {
			"weapon_sheet": "res://Assets/Kla'ed/Weapons/PNGs/Kla'ed - Dreadnought - Weapons.png",
			"charge": [0, 11],
			"release": [55, 59],
			"destruction_sheet": "res://Assets/Kla'ed/Destruction/PNGs/Kla'ed - Dreadnought - Destruction.png",
			"destruction_start": 3
		},
		"enemy": {
			"weapon_sheet": "res://Assets/Nautolan/Weapons/PNGs/Nautolan Ship - Dreadnought - Weapons.png",
			"charge": [0, 12],
			"release": [13, 34],
			"destruction_sheet": "res://Assets/Nautolan/Destruction/PNGs/Nautolan Ship - Dreadnought.png",
			"destruction_start": 3
		}
	},
	"Turret": {
		"player": {
			"weapon_sheet": "res://Assets/Kla'ed/Weapons/PNGs/Kla'ed - Frigate - Weapons.png",
			"charge": [0, 2],
			"release": [3, 5],
			"destruction_sheet": "res://Assets/Kla'ed/Destruction/PNGs/Kla'ed - Frigate - Destruction.png",
			"destruction_start": 2
		},
		"enemy": {
			"weapon_sheet": "res://Assets/Nautolan/Weapons/PNGs/Nautolan Ship - Frigate - Weapons.png",
			"charge": [0, 4],
			"release": [5, 8],
			"destruction_sheet": "res://Assets/Nautolan/Destruction/PNGs/Nautolan Ship - Frigate.png",
			"destruction_start": 2
		}
	}
}

const PROJECTILES := {
	"ray": {
		"player": {"texture": "res://Assets/Kla'ed/Projectiles/PNGs/Kla'ed - Ray.png", "frames": 4},
		"enemy": {"texture": "res://Assets/Nautolan/Weapon Effects - Projectiles/PNGs/Nautolan - Ray.png", "frames": 4}
	},
	"torpedo": {
		"player": {"texture": "res://Assets/Kla'ed/Projectiles/PNGs/Kla'ed - Torpedo.png", "frames": 3},
		"enemy": {"texture": "res://Assets/Nautolan/Weapon Effects - Projectiles/PNGs/Nautolan - Rocket.png", "frames": 6}
	},
	"bullet": {
		"player": {"texture": "res://Assets/Kla'ed/Projectiles/PNGs/Kla'ed - Bullet.png", "frames": 4},
		"enemy": {"texture": "res://Assets/Nautolan/Weapon Effects - Projectiles/PNGs/Nautolan - Bullet.png", "frames": 8}
	},
	"wave": {
		"player": {"texture": "res://Assets/Kla'ed/Projectiles/PNGs/Kla'ed - Wave.png", "frames": 6},
		"enemy": {"texture": "res://Assets/Nautolan/Weapon Effects - Projectiles/PNGs/Nautolan - Wave.png", "frames": 6}
	}
}

const SHIELD_COLOR := Color(0.45, 0.85, 1.0)

# Glow of charges, beams and impacts.
const SHOT_COLORS := {
	"player": Color(1.0, 0.2, 0.45),
	"enemy": Color(0.95, 1.0, 0.35)
}

# Fleets are named after their ships. Names must not contain commas: they are saved in CSV files.
# place: units from the left edge, then units behind the fleet's own front line.
const ENEMY_FLEETS := {
	"4 Railguns": [
		{"type": "Railgun", "place": Vector2(75, 0)},
		{"type": "Railgun", "place": Vector2(375, 0)},
		{"type": "Railgun", "place": Vector2(675, 0)},
		{"type": "Railgun", "place": Vector2(375, 110)}
	],
	"4 Torpedo ships": [
		{"type": "Torpedo", "place": Vector2(150, 0)},
		{"type": "Torpedo", "place": Vector2(300, 0)},
		{"type": "Torpedo", "place": Vector2(450, 0)},
		{"type": "Torpedo", "place": Vector2(600, 0)}
	],
	"4 Bulwarks": [
		{"type": "Bulwark", "place": Vector2(150, 0)},
		{"type": "Bulwark", "place": Vector2(300, 0)},
		{"type": "Bulwark", "place": Vector2(450, 0)},
		{"type": "Bulwark", "place": Vector2(600, 0)}
	],
	"2 Bulwarks + 2 Railguns behind": [
		{"type": "Bulwark", "place": Vector2(225, 0)},
		{"type": "Bulwark", "place": Vector2(525, 0)},
		{"type": "Railgun", "place": Vector2(225, 110)},
		{"type": "Railgun", "place": Vector2(525, 110)}
	],
	"2 Bulwarks + 2 Torpedo ships behind": [
		{"type": "Bulwark", "place": Vector2(225, 0)},
		{"type": "Bulwark", "place": Vector2(525, 0)},
		{"type": "Torpedo", "place": Vector2(225, 110)},
		{"type": "Torpedo", "place": Vector2(525, 110)}
	],
	"1 Bulwark + 3 Railguns behind": [
		{"type": "Bulwark", "place": Vector2(375, 0)},
		{"type": "Railgun", "place": Vector2(225, 110)},
		{"type": "Railgun", "place": Vector2(375, 110)},
		{"type": "Railgun", "place": Vector2(525, 110)}
	],
	"2 Torpedo ships + 2 Railguns behind": [
		{"type": "Torpedo", "place": Vector2(300, 0)},
		{"type": "Torpedo", "place": Vector2(450, 0)},
		{"type": "Railgun", "place": Vector2(150, 110)},
		{"type": "Railgun", "place": Vector2(600, 110)}
	],
	"2 Bulwarks + 1 Railgun + 1 Torpedo ship behind": [
		{"type": "Bulwark", "place": Vector2(225, 0)},
		{"type": "Bulwark", "place": Vector2(525, 0)},
		{"type": "Railgun", "place": Vector2(300, 110)},
		{"type": "Torpedo", "place": Vector2(450, 110)}
	]
}

const FLEET_ORDER := ["4 Railguns", "4 Torpedo ships", "4 Bulwarks", "2 Bulwarks + 2 Railguns behind", "2 Bulwarks + 2 Torpedo ships behind", "1 Bulwark + 3 Railguns behind", "2 Torpedo ships + 2 Railguns behind", "2 Bulwarks + 1 Railgun + 1 Torpedo ship behind"]

const SHIP_TYPE_ORDER := ["Railgun", "Torpedo", "Bulwark"]


# The weapons of a ship type, with or without its passive upgrade.
static func weapons_of(type: String, upgraded: bool) -> Array:
	var weapons: Array = SHIP_STATS[type]["weapons"].duplicate()
	if upgraded and PASSIVES[type].has("weapon"):
		weapons[0] = weapons[0].merged(PASSIVES[type]["weapon"], true)
	return weapons
