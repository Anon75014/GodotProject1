# Single battle

What happens when two fleets meet: ships, weapons, placement, rules and visuals. Every mode uses it. Numbers are tuned in [BALANCE.md](BALANCE.md).

## Built now

### Ships

There are three classes, built from three ships. More variety comes from [branches](#branches), not from more classes. [Decided] Snipers beat breakers, breakers beat armored ships, armored ships beat snipers. [Decided]

| Class | Ship | Role | Weak spot |
|---|---|---|---|
| Sniper | Railgun | Heavy shots from far away, in a wide cone; breaks shields | Armor, and enemies close beside it |
| Breaker | Torpedo ship | Fragile hull behind a small shield; torpedoes explode and ignore armor | Shields; cannot fire sideways or behind |
| Armored | Bulwark | Heavy front armor, a weak long-range gun, and a volley on each side that hits what it passes | Torpedoes; a ship exactly straight ahead only faces the light gun |

These numbers are balanced at 4 ships against 4. Before changing them, change the enemy formations.

| | Railgun | Torpedo ship | Bulwark |
|---|---|---|---|
| In one sentence | Shoots hard, from far away, and breaks shields | Behind a shield, launches slow torpedoes that explode and ignore armor | Shrugs off frontal fire and hits what it passes on either side |
| Beats | Torpedo ship | Bulwark | Railgun |
| HP | 80 | 45 | 150 |
| Shield | None | 25, absorbed before HP | None |
| Speed (units/s) | 80 | 80 | 80 |
| Targets first | Torpedo ship | Bulwark | Railgun |
| Front weapon | Railgun | Torpedo | Light gun |
| Damage | 45 | 75, plus 40 around the target | 5 |
| Damage to shields | Double | Half | Normal |
| Reload | 1.4 s | 1.1 s | 1 s |
| Shape | Cone: 30 degrees either side, 650 long | Circle in front: radius 200, touching the ship, so 400 at most | Line: 100 wide, 900 long |
| Ignores frontal armor | No | Yes | No |
| Second weapon | Small gun: 10 damage, 1 s reload | None | Volley: 80 damage, once per enemy passed, ignores armor |
| Its shape | The rest of a circle of radius 250: sides and rear | | An arc on each side: 30 degrees either side of straight sideways, radius 175, starting at the ship |
| Damage taken from the front | 100% | 100% | 50% |

### Field

- The field is 750 units wide. The two front lines start **1000 units** apart, or 1400 in Crossfire. Large battles need room, so this distance stays wide. [Decided]
- On screen, the player is on the left and flies to the right. In the rules, the player moves up and the enemy moves down.
- A ship leaves the field when it reaches the opposing side's front line. In Crossfire, it hits the base instead.

Units are simulation distances, not screen pixels. Combat always uses units. The display converts them to pixels with **one scale factor** for the whole field, during both setup and battle. Changing the screen size must never change the result of a fight.

Two ships starting on the front lines meet after about 6 seconds. Two facing Railguns first fire after about 2.2 s; a front-line Bulwark facing an enemy fires after less than 1 s.

### Placement

There is no grid: ships are dragged freely onto the player's side, in the style of Mechabellum. [Decided]

- A ship can be dropped anywhere in the player's zone: the full width of the field, from the front line to 220 units behind it.
- Positions snap to invisible steps of 25 units.
- Ship centers must stay at least 100 units apart. An invalid position is shown while dragging, and dropping there returns the ship to where it came from.
- Ship centers must stay at least 50 units from the side edges.
- While a ship is being placed, its attack range appears at low opacity: the exact shape of each weapon, fainter for weak guns.
- Enemies that will cross one of these shapes if both ships survive are highlighted.

### Combat rules

A weapon can hit an enemy whose center is inside its shape.

1. Ships move straight at constant speed and never collide or block movement.
2. **Guns and torpedo launchers** target the nearest enemy inside their shape, by true distance. On a tie, pick the leftmost enemy. **Each ship has a priority target,** the type it counters: if one is inside the shape, it is chosen before any other, even if it is further away.
3. Weapons on the same ship reload separately and can fire at the same time.
4. The first shot fires as soon as a target is in range.
5. The Railgun, small gun and light gun hit instantly in the simulation.
6. **Torpedoes** travel at 400 units/s and follow their target. If the target is gone, the torpedo explodes at its last position. A torpedo already launched still explodes if its ship dies.
7. **A torpedo explosion** deals 75 to its target and 40 to every other enemy within 120 units of it. It ignores armor and never hurts allies.
8. Frontal armor reduces damage until the two ships are level, except from weapons that ignore it.
9. **A shield** absorbs damage before HP. The hit that breaks it is fully absorbed: nothing carries over to HP. A broken shield does not come back during the battle. Armor does not protect a shield. The Railgun does double damage to shields, torpedoes and their explosions half.
10. **The crossing volley** triggers when an enemy enters one of its two side arcs. It never hits an enemy exactly straight ahead. Each Bulwark hits each enemy at most once, and can hit several at the same moment, on both sides.
11. A ship at 0 HP or less is destroyed.
12. Combat ends when every ship is destroyed or has left the field. It may end early only if no ship can fire again, including behind it, and no torpedo is in flight.

Each step lasts 1/60 s: move every ship and torpedo, then choose all targets, shots and explosions, then apply all damage together.

**The choices behind these rules**

- All ships fly straight at the same constant speed, so the formation the player places is the one that reaches the enemy. [Decided]
- Circling and chasing were considered and dropped for now. [Decided]
- Priority targets keep a Bulwark in front from absorbing every Railgun shot. [Decided]
- Railguns break shields but are weak against armor. Torpedoes ignore armor but are weak against shields. [Decided]
- Each weapon covers its own shape, so where a ship can fire depends on the ship. [Decided]
- Only the Railgun can fire behind it, with a weak gun. [Proposed]
- Torpedoes have a medium range and explode, [Decided] which punishes tight groups. [Proposed]
- Destroyed ships explode visually only, with no damage. This avoids chain reactions that are hard to read. [Proposed]
- Ships never collide. When they overlap, one passes above the other. This is visual only. [Decided]

### Combat Test

The player arranges a fleet against a visible enemy fleet and watches the two clash. **It succeeds if** the player loses, understands why, and wants to move one ship and try again.

1. The player chooses one of the eight enemy fleets and sees its formation.
2. They place up to 4 ships of any type by dragging them from the ship tray onto their side of the field. Dropping a ship on the tray or the top bar removes it. Dropping it in an invalid place returns it to where it came from. Starting with fewer ships is allowed.
3. Start runs the battle.
4. The result shows enemies destroyed, enemies escaped and HP left.
5. **Retry** restores the exact same formation, ready to edit.

The screen shows, from top to bottom, the fleet list and the menu button, the battlefield, then the ship tray and the Start button. Labels never overlap the battlefield.

### Enemy fleets

Notation: `R` Railgun, `T` Torpedo ship, `B` Bulwark, then units from the left and units behind the front line. `B225:50` is a Bulwark 225 units from the left, 50 behind.

Bulwarks are always in front. The first three fleets have one ship type, to check that going all in is never too strong.

| Fleet | Formation | Example solution |
|---|---|---|
| 4 Railguns | R75:0 R375:0 R675:0 R375:110 | B150:0 B350:0 B550:0 R350:100 |
| 4 Torpedo ships | T150:0 T300:0 T450:0 T600:0 | R50:0 R250:0 R450:0 R650:0 |
| 4 Bulwarks | B150:0 B300:0 B450:0 B600:0 | T200:25 T350:25 T500:25 T650:25 |
| 2 Bulwarks + 2 Railguns behind | B225:0 B525:0 R225:110 R525:110 | B250:25 T125:125 T325:125 T525:125 |
| 2 Bulwarks + 2 Torpedo ships behind | B225:0 B525:0 T225:110 T525:110 | T225:50 T525:50 R100:150 R400:150 |
| 1 Bulwark + 3 Railguns behind | B375:0 R225:110 R375:110 R525:110 | B75:50 B300:50 B525:50 B475:150 |
| 2 Torpedo ships + 2 Railguns behind | T300:0 T450:0 R150:110 R600:110 | B700:50 R100:175 R275:175 R450:175 |
| 2 Bulwarks + 1 Railgun + 1 Torpedo ship behind | B225:0 B525:0 R300:110 T450:110 | B300:0 T125:125 R325:125 T525:125 |

The example solutions destroy every enemy, sometimes losing a ship.

Letting an enemy escape is a partial success, not a defeat.

When a fleet is too easy or too hard, change its formation before any ship's stats. A stat changes every fight at once.

### Visuals

**Ships** (Void packs by Foozle)

| Ship | Player: Kla'ed | Enemy: Nautolan |
|---|---|---|
| Railgun | Battlecruiser | Battlecruiser |
| Torpedo ship | Torpedo Ship | Torpedo Ship |
| Bulwark | Dreadnought | Dreadnought |

- Player Railgun sprite: `Assets\Kla'ed\Base\PNGs\Kla'ed - Battlecruiser - Base.png`
- Ships are about 100 units wide, matching the minimum spacing. Use whole-number scaling where possible and nearest-neighbor filtering.

**Weapons**

| Weapon | Display |
|---|---|
| Railgun | `Assets\Kla'ed\Projectiles\PNGs\Kla'ed - Ray.png`, stretched from ship to target for about 0.2 s |
| Light gun | Small, quick shots, clearly weaker than a Railgun |
| Railgun's small gun | Small, short shots leaving towards the target |
| Torpedo | A visible torpedo that travels at its real combat speed, then an explosion as wide as its damage area |
| Crossing volley | Both side arcs light up over the exact area they hit, even when there is an enemy on one side only |

Instant weapons may land slightly late on screen; HP and explosions update when the shot appears to land. This delay is display only. Torpedo travel is part of combat, so it needs no extra delay.

**HP arc**

- HP is a curved bar behind the ship.
- It is hidden at full HP, appears at the first damage and stays visible. A ship that starts a fight damaged shows it from the start.
- In Combat Test, selecting a ship during setup shows its HP and its shield.

**Shield**

- It uses each faction's shield art, in front of the ship, and stays visible while it holds.
- It flashes when hit, fades as it weakens, and folds away with a blue flash when it breaks.

**Damage numbers**

- A number floats up from the ship and fades each time damage lands. It shows the damage after armor, rounded. Damage taken by a shield is blue.
- Bigger hits get bigger numbers: tiny for the light gun, large for torpedoes.
- Simultaneous hits on one ship are offset so that they stay readable.

### In the code

| File | What it does |
|---|---|
| `Scenes/Battle/combat_sim.gd` | The combat rules, with no nodes or graphics. The game only displays what it reports |
| `Custom_Ressources/PrototypeShipData.gd` | Ship stats. Each ship has a list of weapons, so adding one of an existing type and shape needs no combat code |
| `Scenes/Battle/weapon_shape.gd` | Weapon shapes, used by both combat and the range display |
| `Scenes/Battle/placement.gd` | Snapping and spacing |
| `Scenes/Battle/battle_view.gd` | Ships and shots on screen, shared by all modes |
| `Scenes/Battle/ship_view.gd`, `battle_effects.gd` | Drawing of ships, shots and explosions |
| `Scenes/Maps/Fight_node_2_portrait.gd` | The Combat Test screen. It is in landscape now, despite its name |

- `BATTLE_PACE` in the ship data multiplies all speeds and divides all reloads, in the game and in simulations.
- Once no more shots are possible, survivors fly on for 1 s (`END_DELAY`), then the result opens.
- The background image is darkened in battle (`BACKGROUND_BRIGHTNESS`); the file is unchanged.

## Next

Nothing before the ship upgrades of [Crossfire](CROSSFIRE.md#next).

## Later and ideas

### Branches

When it levels up, each ship specializes in one of three ways: a plain version that is simply stronger, or one of two subclasses that change how it plays. [Decided]

The names and effects below are [Proposed].

| Ship | Veteran (plain) | Elite subclass: a stronger ship | Fleet subclass: helps the others |
|---|---|---|---|
| Bulwark | Stronger Bulwark | **Reaver:** less armor; its side volleys hit harder and reach further | **Guardian:** gives a shield to the ships placed near it |
| Railgun | Stronger Railgun | **Lancer:** one huge shot with a slow reload | **Flak:** weaker shots that explode and hit groups |
| Torpedo ship | Stronger Torpedo ship | **Siege:** one giant torpedo with a big explosion | **Carrier:** launches drones ahead of the fleet |

- Support is a direction the Bulwark can take, not a class of its own. [Decided]
- Stasis, which slows enemies, is an upgrade for a support ship and not a ship. [Decided] It would belong to the Guardian, along with repairing nearby allies. [Proposed]
- Drones fly straight ahead, absorb shots and explode on contact. Enemies can shoot them down. Flak clears them, and they waste a Lancer's shot. [Proposed]

**Rules for every branch** [Proposed]

- A branch keeps its class's weak spot and its priority target.
- Veteran is reliable in every fight. The two subclasses are better in the right formation and worse in the wrong one.
- Each subclass changes where the player wants to place the ship.

**What the current combat rules mean for these branches.** These points need an answer before building them. The fixes are [Proposed].

| Branch | Problem | Possible fix |
|---|---|---|
| Lancer | The hit that breaks a shield does nothing more, so a Torpedo ship's small shield would absorb the whole huge shot. The Lancer could then lose to the ship it should beat. | Its leftover damage passes through a broken shield |
| Siege | A Torpedo ship needs two torpedoes to destroy a Bulwark, and one giant torpedo leaves no second chance. | One hit must be enough to destroy a base Bulwark (150 HP) |
| Carrier | Railguns fire at Torpedo ships first, even past closer targets, so they would ignore the drones. | Drones count as Torpedo ships when enemies choose a target |
| Guardian | Any shield fully absorbs the hit that breaks it, so even a tiny one cancels a whole Railgun shot or torpedo. | Limit how many ships it protects, not only the size of the shield |
| Guardian | Torpedo ships already have a shield. | Decide whether the two add up |
| Reaver | Longer side volleys leave Railguns fewer safe places. | It must still miss a ship exactly straight ahead |

**First test:** one pair at a time, starting with **Guardian against Reaver**, the clearest contrast and the first support ship. [Proposed] The problems above need an answer first. How to compare branches is in [BALANCE.md](BALANCE.md#comparing-branches).

### Set aside

- **Missile ship** (salvo over the front line) and **assassin** (targets the ship furthest back): possible later branches or upgrades.
- **Stinger** (strong rear fire), **Minelayer** (leaves mines) and **Raider** (earns extra scrap by reaching the far edge): a later addition that trades fighting strength for resources and fewer escapees. [Decided in principle] Whether they become ships, branches or upgrades is open. The Stinger must stay clearly better at rear fire than the Railgun's small rear gun.
- Ramming ships and stealing enemy ships were rejected. [Decided] The kamikaze order replaces ramming (see Kamikaze).

### Active weapons

The player picks a weapon, then a ship, then aims (for example a laser in a straight line) and clicks to fire. [Decided in principle]

Proposed details: time slows while aiming, each weapon belongs to a ship and is lost with it, and weapons share one energy pool.

#### Kamikaze

Before a fight, the crew evacuates a ship and leaves it on autopilot, ready to blow up.

- The player turns it on per ship before the fight. That ship's weapons are off for the whole fight. [Decided]
- The player detonates it with a button press during the fight. [Decided]
- Because the crew escapes, the sacrificed ship passes on part of its XP. [Decided] Half of it goes to one ship the player chooses. [Proposed]
- The blast hurts every ship in range, allies included. [Proposed]
- If the ship is destroyed before the button is pressed, there is no blast. [Proposed]
- If the button is never pressed and the ship crosses the field, it survives and its crew returns. [Proposed]
- The blast radius is visible during setup and battle, and the blast looks clearly different from an ordinary explosion. [Proposed]
- The blast grows with the ship's level. [Proposed]
- Each kamikaze ship has one large button at the bottom of the screen. [Proposed]
- The game warns the player before they blow up their last ship, since that ends the run. [Proposed]
- It could be the first active weapon to build, because it needs no aiming. In simulations, it detonates when the most enemies are in range. [Proposed]

### Smaller ideas

- Front, side and rear armor can differ. [Proposed]
- A battle has three phases: approach, crossing and aftermath. Some ships could be made for the aftermath.

### Open questions

- How many ships fight at once? About 10 per side at most. [To test]
- How many active weapons per fight, and how strong?
- Is the aftermath phase fun enough to deserve its own ships?
- How strong must the Veteran be to compete with the two subclasses?

## History: 22 and 23 December 2026

These two days were spent on a single battle. Later changes are in [LOG.md](../LOG.md).

### Changes

All of these steps are built, except step 3, which step 7 replaced.

| Step | Change |
|---|---|
| 1. Pace | Speeds 35 / 45 / 40 become 70 / 90 / 80. Railgun and Torpedo reloads go from 3 s to 1.5 s. |
| 1b. Same speed | Every ship moves at 80. |
| 2. Bulwark | Gains the light front gun. Its volley also hits enemies in its own lane. |
| 3. Rear guns | All ships gain the rear gun. |
| 4. Torpedoes | Range 300 becomes 500. Torpedoes take time to arrive and explode. Torpedo ship HP goes from 90 to 45. |
| 5. Placement | Free positions replace columns and rows. No stat changes. |
| 6. Feedback | HP arc and damage numbers. Display only. |
| 7. Weapon shapes | Each weapon gets its own shape, as in the table above. Replaces step 3. |
| 8. Shields | Torpedo ships get a shield of 60. Railguns do double damage to shields, torpedoes half. Torpedo range goes from 500 to 400 and reload from 1.5 to 2 s. Bulwark HP goes from 200 to 150. |
| 9. Torpedo timing | Torpedo reload goes from 2 to 1.25 s, and the Bulwark's side arcs from 45 to 30 degrees. |
| 10. Lighter torpedoes | Torpedo damage goes from 100 to 75 and Railgun HP from 70 to 80. A Railgun survives one torpedo, and two still destroy a Bulwark. |
| 11. Volley blind spot | The Bulwark's side arcs start at the ship instead of 50 units away, so the volley also hits enemies almost straight ahead. |
| 12. Faster Railguns | Railgun reload goes from 1.5 to 1.4 s and its cone from 25 to 30 degrees either side. 1.25 s and 35 degrees were too strong. |
| 13. Weaker shield | The Torpedo ship's shield goes from 60 to 25. A Railgun still needs two shots, but small guns now break the shield quickly. |
| 14. Faster torpedoes | Torpedo reload goes from 1.25 to 1.1 s. |

**Why 45 HP in step 4:** with 90 HP and a range of 500, a Torpedo ship launches before the Railgun's second shot, and both die. At 45 HP, one Railgun shot kills it before it is in range.

**Why a shield in step 8:** once Railguns aimed at Torpedo ships first, one shot was enough to remove each of them. Now the first shot breaks the shield and the second destroys the ship. Head-on, the second shot came at 410 units (425 since step 12), before the torpedo range of 400.

**Why step 9:** with a 2 s reload, the second torpedo left when the ships were 80 units apart, after the volley could fire. Now two torpedoes land first, and destroy a Bulwark up to 125 units sideways.

### Playtests

| Date | What was noticed | What changed |
|---|---|---|
| 22 Dec | Very slow start: the fleets approach and nothing happens. Torpedoes lack range and impact | Steps 1 to 6 |
| 23 Dec | The Bulwark's front gun is too strong against Torpedo ships. The end drags a bit | Front gun damage from 8 back to 5, end delay of 1 s |
| 23 Dec | Bulwarks reach close range before Torpedo ships can kill them | Step 9 |
| 23 Dec | The volley looks like it only fires on one side | Display only: it is now drawn on both sides, over the area it hits |
| 23 Dec | Bulwarks rarely wipe out fleets, even those made mostly of Railguns | Step 11. Two thirds of the surviving Railguns were in the blind spot |
| 23 Dec | Railguns struggle against Torpedo ships | Step 12, first with a 1.25 s reload and a 35 degree cone |
| 23 Dec | Railguns are now too strong and wipe out too much | Reload up to 1.4 s, cone down to 30 degrees |
| 23 Dec | 4 Torpedo ships win too often for a fleet of a single type | Step 13 |
| 23 Dec | With the weaker shield, Bulwarks are a bit too strong | Step 14 |

### Decisions and rejected ideas

| Date | Topic | Outcome |
|---|---|---|
| 22 Dec | Ships | The Bulwark and the Broadsider merge into one ship. The Torpedo ship is added as its counter |
| 22 Dec | Slow start | Faster ships and reloads, not a shorter starting gap, so that large battles are not crowded |
| 22 Dec | Placement | Free placement replaces a grid with 3 rows |
| 22 Dec | Speed | All ships move at the same speed and keep their formation |
| 22 Dec | Balancing | Simulations without graphics are a goal of the prototype |
| 22 Dec | Screen | Portrait, 540 x 1200, for phones. Dropped on 24 December for a computer screen |
| 22 Dec | Pulsar | Now part of the Bulwark, which clears swarms up close |
| 23 Dec | Targets | Each ship fires first at the type it counters, so that a Bulwark in front does not absorb every shot |
| 23 Dec | Rear guns for every ship | Rejected: each weapon gets its own shape instead |
| 23 Dec | Balance goals | Every fleet between 30 and 70%, single-type fleets at the bottom, with hard counters |
| 23 Dec | Simulated formations | Formations a player is likely to try, not the old grid or random positions |
| 23 Dec | Results | Wipeouts, clear, close and pyrrhic wins are counted apart |
| 23 Dec | Enemy fleets | Eight new ones, named after their ships, three of them with a single ship type |
| 23 Dec | Lower Bulwark HP | Rejected: two torpedoes would still be needed. Torpedoes fire faster instead |
| 23 Dec | The three ships | They look balanced |
