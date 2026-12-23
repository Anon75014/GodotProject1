# Prototype 1

What we want to build and the rules it follows. Progress lives in `STATUS.md`; the long-term vision lives in `DESIGN.md`.

If the files disagree, this one wins for the prototype.

## Two goals

### 1. A playable demo

A player opens the game, sees an enemy fleet, arranges their own and watches the two clash.

**It succeeds if** the player loses, understands why, and wants to move one ship and try again.

### 2. Ships and weapons that can be balanced by simulation

The same combat code can run thousands of battles without graphics, so ship and weapon numbers are tuned with evidence and not only by feel.

**It succeeds if** changing one number and rerunning the simulation shows what became too strong, too weak or unsolvable.

## Principles

- **Placement is the game.** Ships fly straight and fight automatically.
- **Something is always happening.** Shots start within the first seconds and hits feel strong.
- **Counters are visible.** Railguns beat Torpedo ships, Torpedo ships beat Bulwarks, Bulwarks beat Railguns, for reasons the player can see.
- **No luck in combat.** The same formations always give the same result.
- **One set of rules.** The demo and the simulation run the same combat code. Never write a second version for testing.
- **Combat never depends on visuals.** Visuals display the result; they never decide it.
- **Ships and weapons are data.** Changing a stat, or adding a ship that uses an existing weapon type, needs no change to combat code.
- **Phone first.** Portrait, tap and drag only, large targets, no internet needed. Development can happen on PC.

## Player flow

1. The player chooses one of the eight enemy fleets and sees its formation.
2. They place up to 4 ships of any type by dragging them from the ship tray onto their side of the field. Dragging a ship off the field removes it. Starting with fewer ships is allowed.
3. Start runs the battle.
4. The result shows enemies destroyed, enemies escaped and HP left.
5. **Retry** restores the exact same formation, ready to edit.

## Ships

All numbers are starting values, meant to be tuned.

| | Railgun | Torpedo ship | Bulwark |
|---|---|---|---|
| In one sentence | Shoots hard, from far away | Launches slow torpedoes that explode and ignore armor | Shrugs off frontal fire and hits what it passes on either side |
| Beats | Torpedo ship | Bulwark | Railgun |
| HP | 70 | 45 | 200 |
| Speed (units/s) | 70 | 90 | 80 |
| Front weapon | Railgun | Torpedo | Light gun |
| Damage | 45 | 100, plus 40 around the target | 8 |
| Reload | 1.5 s | 1.5 s | 1 s |
| Shape | Cone: 25 degrees either side, 650 long | Circle in front: radius 250, touching the ship, so 500 at most | Line: 100 wide, 900 long |
| Ignores frontal armor | No | Yes | No |
| Second weapon | Small gun: 10 damage, 1 s reload | None | Volley: 80 damage, once per enemy passed, ignores armor |
| Its shape | The rest of a circle of radius 250: sides and rear | | An arc on each side: 45 degrees either side of straight sideways, radius 175, starting 50 units from the center |
| Damage taken from the front | 100% | 100% | 50% |

**What each shape means**

| Ship | Strong | Weak |
|---|---|---|
| Railgun | Far away, up to 275 units sideways | Close flanks, where only the small gun fires |
| Torpedo ship | Medium distance, groups | Cannot fire sideways or behind |
| Bulwark | Passing beside an enemy | An enemy straight ahead only faces the light gun |

These shapes replace the 150-unit sideways reach of every weapon, and the rear gun that all three ships were going to get.

### What changes at each step

Steps 1 to 6 describe the rules before weapon shapes.

| Step | Change from the current build |
|---|---|
| 1. Pace | Speeds 35 / 45 / 40 become 70 / 90 / 80. Railgun and Torpedo reloads go from 3 s to 1.5 s. |
| 2. Bulwark | Gains the light front gun. Its volley also hits enemies in its own lane. |
| 3. Rear guns | All ships gain the rear gun. |
| 4. Torpedoes | Range 300 becomes 500. Torpedoes take time to arrive and explode. Torpedo ship HP goes from 90 to 45. |
| 5. Placement | Free positions replace columns and rows. No stat changes. |
| 6. Feedback | HP arc and damage numbers. Display only. |
| 7. Weapon shapes | Each weapon gets its own shape, as in the table above. The light gun goes from 5 to 8 damage. Replaces step 3. |

**Why 45 HP in step 4:** with 90 HP and a range of 500, a Torpedo ship launches before the Railgun's second shot, and both die. At 45 HP, one Railgun shot kills it before it is in range.

## Field

- The field is 750 units wide. The two front lines start **1000 units** apart. This distance stays, so that large battles have room.
- The player moves up, the enemy moves down.
- A ship leaves the field when it reaches the opposing side's front line.

Units are simulation distances, not screen pixels. Combat always uses units. The display converts them to pixels with **one scale factor** for the whole field, during both setup and battle. Changing the screen size must never change the result of a fight.

Two ships starting on the front lines meet after roughly 5.5 to 7 seconds. Two facing Railguns first fire after about 2.5 s; a front-line Bulwark facing an enemy fires after less than 1 s.

### Placement

**Until step 5**, ships use the existing grid: 5 columns centered at 75, 225, 375, 525 and 675 units from the left. The player has 3 rows and the enemy 2, each 110 units behind the previous one. Row 1 is on the front line.

**From step 5**, there is no visible grid:

- A ship can be dropped anywhere in the player's zone: the full width of the field, from the front line to 220 units behind it.
- Positions snap to invisible steps of 25 units.
- Ship centers must stay at least 100 units apart. An invalid position is shown while dragging, and dropping there returns the ship to where it came from.
- Ship centers must stay at least 50 units from the side edges.
- While a ship is dragged or selected, its attack range appears at low opacity: the exact shape of each weapon, fainter for weak guns.
- Enemies that will cross one of these shapes if both ships survive are highlighted.
- Enemy fleets keep their current positions, written as coordinates.

## Combat rules

A weapon can hit an enemy whose center is inside its shape.

1. Ships move straight at constant speed and never collide or block movement.
2. **Guns and torpedo launchers** target the nearest enemy inside their shape, by true distance. On a tie, pick the leftmost enemy.
3. Weapons on the same ship reload separately and can fire at the same time.
4. The first shot fires as soon as a target is in range.
5. The Railgun, small gun and light gun hit instantly in the simulation.
6. **Torpedoes** (from step 4) travel at 400 units/s and follow their target. If the target is gone, the torpedo explodes at its last position. A torpedo already launched still explodes if its ship dies.
7. **A torpedo explosion** deals 100 to its target and 40 to every other enemy within 120 units of it. It ignores armor and never hurts allies.
8. Frontal armor reduces damage until the two ships are level, except from weapons that ignore it.
9. **The crossing volley** triggers when an enemy enters one of its two side arcs. Enemies less than 50 units sideways are never hit by it. Each Bulwark hits each enemy at most once, and can hit several at the same moment.
10. A ship at 0 HP or less is destroyed.
11. Combat ends when every ship is destroyed or has left the field. It may end early only if no ship can fire again, including behind it, and no torpedo is in flight.

Each step lasts 1/60 s: move every ship and torpedo, then choose all targets, shots and explosions, then apply all damage together.

## Screen layout

Designed for 540 x 1200 in portrait. Heights are a guide.

| Area | Height |
|---|---|
| Top bar: fleet name and menu | 50 px |
| Battlefield | 980 px |
| Ship tray and Start button | 170 px |

- The whole field fits at a scale of about 0.68 pixels per unit.
- There is no separate inventory and no unusable area.
- Labels never overlap the battlefield.

## Visuals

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
| Crossing volley | A burst on both sides of the Bulwark |

Instant weapons may land slightly late on screen; HP and explosions update when the shot appears to land. This delay is display only. Torpedo travel is part of combat, so it needs no extra delay.

**HP arc** (step 6)

- HP is a curved bar behind the ship: below the player's ships, above the enemy's.
- It is hidden at full HP, appears at the first damage and stays visible. A ship that starts a fight damaged shows it from the start.
- During setup, selecting a ship shows its HP. Nothing depends on hovering, because phones have no hover.

**Damage numbers** (step 6)

- A number floats up from the ship and fades each time damage lands. It shows the damage after armor, rounded.
- Bigger hits get bigger numbers: tiny for the light gun, large for torpedoes.
- Simultaneous hits on one ship are offset so that they stay readable.

## Enemy fleets

Notation: `R` Railgun, `T` Torpedo ship, `B` Bulwark, then units from the left and units behind the front line. `B225:50` is a Bulwark 225 units from the left, 50 behind.

Bulwarks are always in front. The first three fleets have one ship type, to check that going all in is never too strong.

| Fleet | Formation | Example solution |
|---|---|---|
| 4 Railguns | R75:0 R375:0 R675:0 R375:110 | B150:0 B350:0 B550:0 R350:100 |
| 4 Torpedo ships | T150:0 T300:0 T450:0 T600:0 | B100:25 B200:25 R450:150 R700:150 |
| 4 Bulwarks | B150:0 B300:0 B450:0 B600:0 | T225:0 T375:0 T525:0 T675:0 |
| 2 Bulwarks + 2 Railguns behind | B225:0 B525:0 R225:110 R525:110 | B175:25 B575:25 T200:125 T450:125 |
| 2 Bulwarks + 2 Torpedo ships behind | B225:0 B525:0 T225:110 T525:110 | B625:25 T100:125 T400:125 T700:125 |
| 1 Bulwark + 3 Railguns behind | B375:0 R225:110 R375:110 R525:110 | B75:0 B375:0 B675:0 T425:100 |
| 2 Torpedo ships + 2 Railguns behind | T300:0 T450:0 R150:110 R600:110 | B175:50 B575:50 R150:150 R400:150 |
| 2 Bulwarks + 1 Railgun + 1 Torpedo ship behind | B225:0 B525:0 R300:110 T450:110 | B150:25 B300:25 R50:175 T450:175 |

The example solutions destroy every enemy, sometimes losing a ship.

Letting an enemy escape is a partial success, not a defeat.

## Simulation

Runs in Godot without graphics, using the same combat code and ship data as the demo.

### Check the rules

Ships are written as column and row of the former grid: `B31` is a Bulwark in column 3, row 1.

These fights are automated tests. Each cell shows player HP left / enemy HP left, in the order the ships are listed. HP is rounded; 0 means destroyed. Allow small differences, but the outcome must match. **Bold** marks a result that changes on purpose at that step.

| Player | Enemy | Step 1: pace | Step 2: Bulwark | Step 3: rear guns (not built) | Step 4: torpedoes | Weapon shapes |
|---|---|---|---|---|---|---|
| R31 | T31 | 70 / 0 | 70 / 0 | 70 / 0 | 70 / 0 | 70 / 0 |
| T31 | B31 | 90 / 0 | **60 / 0** | 60 / 0 | **20 / 0** | **5 / 0** |
| T31 | B41 | 90 / 0 | **60 / 0** | 60 / 0 | **20 / 0** | **45 / 0** |
| B31 | R41 | 133 / 0 | 133 / 0 | 133 / 0 | 133 / 0 | **150 / 0** |
| B31 | R31 | 133 / 70 | **133 / 0** | 133 / 0 | 133 / 0 | **113 / 22** |
| B31 | B41 | 120 / 120 | **105 / 105** | **85 / 85** | 85 / 85 | **120 / 120** |
| B31 | B31 | 200 / 200 | **105 / 105** | **85 / 85** | 85 / 85 | **176 / 176** |
| R31 | R31 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| B31 T32 | R21 R41 | 88, 90 / 0, 0 | 88, 90 / 0, 0 | 88, 90 / 0, 0 | **88, 45 / 0, 0** | **100, 45 / 0, 0** |
| T21 T31 | R21 R41 | 0, 0 / 70, 70 | 0, 0 / 70, 70 | 0, 0 / 70, 70 | 0, 0 / 70, 70 | 0, 0 / 70, 70 |
| T21 T31 | R31 | 0, 90 / 0 | 0, 90 / 0 | 0, 90 / 0 | **0, 0 / 0** | 0, 0 / 0 |

- **Step 1 changes no result.** Doubling every speed and halving every reload plays the same fight twice as fast. Any difference is a bug.
- **Weapon shapes:** a Bulwark's volley no longer hits straight ahead, so R31 survives B31.
- **Step 5 changes no result** when ships stand at the old grid positions. Any difference is a bug.
- Step 6 is display only.

### Measure the balance

Run player formations against each enemy fleet and save the results to a CSV file. The formations are ones a player is likely to try, not purely random ones:

- All 15 ship combinations are tested equally often.
- Bulwarks are in front and the others 100 to 150 units behind. Without Bulwarks, Torpedo ships are in front of Railguns.
- Rows are evenly spaced, with varying width and side position. Fleets of one ship type may keep one or two ships behind.
- The enemy fleets are included as player formations.
- The sample is always the same, so that runs can be compared.

For each fleet, report:

- the share of formations that destroy every enemy
- which ship combinations manage it
- how often each ship type appears in winning formations
- average HP left

### Balance targets

First guesses, to be adjusted after playing:

- Each fleet can be beaten by at least three different ship combinations.
- Every ship type appears in some winning formations, and none is needed against every fleet.
- Almost no formation beats every fleet.
- The triangle holds: each ship beats the one it should.

Simulation finds broken numbers. It does not tell us whether a fight is fun or readable; only playing does.

## To test later

Not part of the current steps. Ask before building.

- **Large battles**, up to about 10 ships per side, with new enemy fleets.

## Out of scope

XP, scrap, shops, recruitment between battles, reserve ships, repairs, upgrades (including ships that explode when destroyed), active weapons, returning enemies, separate rear armor values, drones, shields, further ship types, final art and sound. The existing map can stay as a way into a battle but gets no new features.

New ship types come after these three are balanced and fun.

## Instructions for the coding agent

- Read this file and `STATUS.md` before starting.
- Build only what is listed here. If a rule is missing or unclear, ask.
- Work on one item from the "Next" list in `STATUS.md` at a time, then stop so it can be tested.
- Update `STATUS.md` after each step. Do not change this file without approval.
