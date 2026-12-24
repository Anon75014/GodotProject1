# Prototype 1

What we want to build and the rules it follows. Progress lives in `STATUS.md`; the long-term vision lives in `DESIGN.md`.

If the files disagree, this one wins for the prototype.

The prototype has one combat system and three ways to use it: **Combat Test** (built), **Crossfire Test**, the base battle (next) and the **roguelite run test** (later). `DESIGN.md` explains the two directions.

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

These numbers are balanced at 4 ships against 4 (see `STATUS.md`). Before changing them, change the enemy formations.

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

**What each shape means**

| Ship | Strong | Weak |
|---|---|---|
| Railgun | Far away, up to 325 units sideways | Close flanks, where only the small gun fires |
| Torpedo ship | Medium distance, groups | Cannot fire sideways or behind |
| Bulwark | Passing beside an enemy | An enemy exactly straight ahead only faces the light gun |

These shapes replace the 150-unit sideways reach of every weapon, and the rear gun that all three ships were going to get.

### How the rules got here

All of these steps are built, except step 3, which step 7 replaced. Steps 1 to 6 describe the rules before weapon shapes. The tables above include every step.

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

## Field

- The field is 750 units wide. The two front lines start **1000 units** apart. This distance stays, so that large battles have room.
- The player moves up, the enemy moves down.
- A ship leaves the field when it reaches the opposing side's front line.

Units are simulation distances, not screen pixels. Combat always uses units. The display converts them to pixels with **one scale factor** for the whole field, during both setup and battle. Changing the screen size must never change the result of a fight.

Two ships starting on the front lines meet after about 6 seconds. Two facing Railguns first fire after about 2.2 s; a front-line Bulwark facing an enemy fires after less than 1 s.

### Placement

There is no grid:

- A ship can be dropped anywhere in the player's zone: the full width of the field, from the front line to 220 units behind it.
- Positions snap to invisible steps of 25 units.
- Ship centers must stay at least 100 units apart. An invalid position is shown while dragging, and dropping there returns the ship to where it came from.
- Ship centers must stay at least 50 units from the side edges.
- While a ship is dragged or selected, its attack range appears at low opacity: the exact shape of each weapon, fainter for weak guns.
- Enemies that will cross one of these shapes if both ships survive are highlighted.
- Enemy fleets are written as coordinates.

The reference fights still use positions of the **former grid**: 5 columns centered at 75, 225, 375, 525 and 675 units from the left, and rows 110 units apart. Row 1 is on the front line.

## Combat rules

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
| Crossing volley | Both side arcs light up over the exact area they hit, even when there is an enemy on one side only |

Instant weapons may land slightly late on screen; HP and explosions update when the shot appears to land. This delay is display only. Torpedo travel is part of combat, so it needs no extra delay.

**HP arc** (step 6)

- HP is a curved bar behind the ship: below the player's ships, above the enemy's.
- It is hidden at full HP, appears at the first damage and stays visible. A ship that starts a fight damaged shows it from the start.
- During setup, selecting a ship shows its HP. Nothing depends on hovering, because phones have no hover.

**Shield** (step 8)

- It uses each faction's shield art, in front of the ship, and stays visible while it holds.
- It flashes when hit, fades as it weakens, and folds away with a blue flash when it breaks.
- During setup, selecting a ship shows its shield next to its HP.

**Damage numbers** (step 6)

- A number floats up from the ship and fades each time damage lands. It shows the damage after armor, rounded. Damage taken by a shield is blue.
- Bigger hits get bigger numbers: tiny for the light gun, large for torpedoes.
- Simultaneous hits on one ship are offset so that they stay readable.

## Enemy fleets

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

## Crossfire (base battle test)

A new mode beside Combat Test, which stays unchanged. The question: **is it fun to watch two fleets clash wave after wave, and to adjust your formation between waves?**

All numbers here are proposals.

### Rules

Combat rules and ship stats are the same as in Combat Test, except for these:

1. Each side has a base with **150 HP**, along the back edge of its placement zone: 220 units behind its front line.
2. Each side has a formation of up to 4 ships. All of it launches at the start, then again every **20 s**. 10 s is available as a setting, to compare. New ships start with full HP and shield, wherever the previous wave is.
3. A ship that reaches the enemy base hits it once and leaves the field. It no longer leaves at the front line.
4. Base damage is **10 x the share of HP the ship has left**. A Railgun with 40 of its 80 HP deals 5. Shields do not count.
5. Ships keep their target rules when two waves overlap. A Bulwark can hit each enemy ship once, including ships of the next wave.
6. The match ends when a base reaches 0 HP. If both do in the same step, it is a draw. After 8 minutes, the base with more HP wins.

**Changes between waves**

7. The player can move ships freely at any time. The change applies from the next wave.
8. The player can change the type of **one ship per wave**, or add one if the fleet has fewer than 4. Ships cannot be removed during a match.
9. The enemy changes **one ship every two waves**: in waves 3, 5, 7 and so on. The player sees the change as soon as the previous wave launches.
10. The enemy picks the counter to the ship type the player uses most, and puts it in place of a ship that type would beat. It never has more than 3 of the type it adds.

### Playable version

- The player picks one of the eight enemy fleets and the time between waves, places up to 4 ships and presses Start.
- During the battle, both formations of the next wave stay visible as faint ships in their zones. The player drags their own to move them.
- Dragging a ship from the tray onto one of these ships replaces it. The tray is dimmed once the change of this wave is used.
- The enemy ship that changes in the next wave is circled, and announced at the top of the screen.
- The screen shows both base HP bars, the time until the next wave, and a pause button. The formation can be edited during a pause.
- When a ship hits a base, show the damage as a number, as for ships.
- No scrap, no shop, no larger fleets during the match.

### Simulation

`Simulations/run_crossfire.gd` runs without graphics, with the same match code as the game. Damage is in base HP.

**Do changes matter?** 72 matches per line: each enemy fleet against the eight fleets and its example solution, used by a simple player. That player either never changes, or turns one ship per wave into the counter to the enemy's most common type.

| Time between waves | Player | Wins | Losses | Draws | Typical match | Reach the 8-minute limit |
|---|---|---|---|---|---|---|
| 20 s | Never changes | 28% | 69% | 3% | 3 min 35 | 2 of 72 |
| 20 s | Changes one ship per wave | **75%** | 24% | 1% | 3 min 56 | 0 of 72 |
| 10 s | Never changes | 21% | 65% | 14% | 3 min 16 | 18 of 72 |
| 10 s | Changes one ship per wave | 69% | 31% | 0% | 4 min 05 | 11 of 72 |

**Fixed fleets, 10 waves.** Each cell is the total damage: to the second fleet's base / to the first fleet's base. An earlier throwaway simulation gave the same numbers.

| First fleet | Second fleet | Every 20 s | Every 10 s | Every 10 s, without the last wave |
|---|---|---|---|---|
| 4 Railguns | 4 Torpedo ships | 256 / 0 | 40 / 0 | 0 / 0 |
| 2 Bulwarks + 2 Railguns | 2 Bulwarks + 2 Torpedo ships | 0 / 150 | 0 / 69 | 0 / 54 |
| 2 Bulwarks + 2 Railguns | 2 Bulwarks + 1 Railgun + 1 Torpedo ship | 273 / 93 | 144 / 4 | 112 / 0 |
| 1 Bulwark + 3 Railguns | 2 Torpedo ships + 2 Railguns | 25 / 62 | 0 / 20 | 0 / 0 |
| 2 Bulwarks + 2 Torpedo ships | 2 Bulwarks + 1 Railgun + 1 Torpedo ship | 72 / 100 | 99 / 10 | 79 / 0 |

What it shows:

- **At 20 s, fixed fleets repeat the same wave,** because waves never meet and combat has no luck. Only a change of formation makes the next wave different.
- **At 10 s, most of the advantage disappears.** Damaged survivors meet a fresh wave about 200 units away. The last wave meets nobody, so its damage must be counted apart: in a real match, waves keep coming.
- **At 10 s, more than half of the pairs of different fleets (15 of 28) end up never damaging a base,** even 4 Railguns against 4 Torpedo ships. This is why 20 s is the default.
- **15 s is not a good compromise:** survivors would be inside the enemy zone just as the new ships appear there.
- **Five of the eight fleets never damage a base when they face themselves.** This is why a match needs a time limit.

### Did it work?

- Did you want to change your formation between waves? Did it make a visible difference?
- Could you tell which side was winning, and why?
- Which interval felt better?
- Did you want to play another match at once?

If watching and adjusting is not fun, a shop will not fix it: go to the roguelite run test. If it is fun, the next step is scrap and buying ships.

## Roguelite run test

After the base battle test. The question: **how worn down is a fleet after several fights, and are the choices between fights interesting?** All numbers are proposals.

- **Start:** 4 ships, one of each type plus one the player chooses.
- **Five fights,** against 2, 3, 3, 4 and 4 enemy ships. Up to 4 ships fight at once.
- **Between fights:** HP carries over, destroyed ships are gone, shields recharge.
- **After each fight, pick one bonus:** repair every ship by 40% of its maximum HP, recruit one basic ship, or give one ship 25% more HP and damage.
- **Then pick the next fight:** a normal one, or one with one more enemy ship that gives two bonuses. Both fleets are visible.
- **End:** the run is won after the fifth fight, and lost when no ship is left. Escaped enemies do not come back yet, but count them.
- **Record after each fight:** ships alive, total HP left, enemies escaped, bonus chosen.

Simulate it first. Play thousands of runs that always repair, then runs that never repair. For each fight, try 1, 10 or 50 formations and keep the best, to imitate a weak, an average and a strong player. Then make it playable with one simple choice screen, without a map.

First target: an average player wins 50 to 60% of runs, with about half the fleet left. If everyone always picks repair, wear is too high. If nobody does, it is too low.

## Simulation

Runs in Godot without graphics, using the same combat code and ship data as the demo.

### Check the rules

Ships are written as column and row of the former grid: `B31` is a Bulwark in column 3, row 1.

These fights are automated tests. Each cell shows player HP left / enemy HP left, in the order the ships are listed. HP is rounded; 0 means destroyed. Allow small differences, but the outcome must match. **Bold** marks a result that changes on purpose at that step.

| Player | Enemy | Step 1: pace | Step 2: Bulwark | Step 3: rear guns (not built) | Step 4: torpedoes | Weapon shapes | Shields | Torpedo timing | Lighter torpedoes | Faster Railguns |
|---|---|---|---|---|---|---|---|---|---|---|
| R31 | T31 | 70 / 0 | 70 / 0 | 70 / 0 | 70 / 0 | 70 / 0 | 70 / 0 | 70 / 0 | **80 / 0** | 80 / 0 |
| T31 | B31 | 90 / 0 | **60 / 0** | 60 / 0 | **20 / 0** | 20 / 0 | **45 / 0** | 45 / 0 | 45 / 0 | 45 / 0 |
| T31 | B41 | 90 / 0 | **60 / 0** | 60 / 0 | **20 / 0** | **45 / 0** | **45 / 50** | **45 / 0** | 45 / 0 | 45 / 0 |
| B31 | R41 | 133 / 0 | 133 / 0 | 133 / 0 | 133 / 0 | **150 / 0** | **100 / 0** | 100 / 0 | 100 / 0 | 100 / 0 |
| B31 | R31 | 133 / 70 | **133 / 0** | 133 / 0 | 133 / 0 | **113 / 40** | **63 / 40** | 63 / 40 | **63 / 50** | 63 / 50 |
| B31 | B41 | 120 / 120 | **105 / 105** | **85 / 85** | 85 / 85 | **120 / 120** | **70 / 70** | 70 / 70 | 70 / 70 | 70 / 70 |
| B31 | B31 | 200 / 200 | **105 / 105** | **85 / 85** | 85 / 85 | **185 / 185** | **135 / 135** | 135 / 135 | 135 / 135 | 135 / 135 |
| R31 | R31 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| B31 T32 | R21 R41 | 88, 90 / 0, 0 | 88, 90 / 0, 0 | 88, 90 / 0, 0 | **88, 45 / 0, 0** | **145, 0 / 0, 0** | **95, 0 / 0, 0** | 95, 0 / 0, 0 | 95, 0 / 0, 0 | 95, 0 / 0, 0 |
| T21 T31 | R21 R41 | 0, 0 / 70, 70 | 0, 0 / 70, 70 | 0, 0 / 70, 70 | 0, 0 / 70, 70 | 0, 0 / 70, 70 | 0, 0 / 70, 70 | 0, 0 / 70, 70 | **0, 0 / 80, 80** | 0, 0 / 80, 80 |
| T21 T31 | R31 | 0, 90 / 0 | 0, 90 / 0 | 0, 90 / 0 | **0, 0 / 0** | 0, 0 / 0 | **45, 0 / 0** | 45, 0 / 0 | 45, 0 / 0 | 45, 0 / 0 |

- **Step 1 changes no result.** Doubling every speed and halving every reload plays the same fight twice as fast. Any difference is a bug.
- **Weapon shapes** also includes the priority targets.
- **Shields** also includes the other changes of step 8. A Torpedo ship alone no longer destroys a Bulwark that is not straight ahead (T31 against B41). **Torpedo timing** fixes this.
- **Weapon shapes:** a Bulwark's volley no longer hits straight ahead, so R31 survives B31.
- **Step 5 changes no result** when ships stand at the old grid positions. Any difference is a bug.
- Step 6 is display only.
- **Steps 13 and 14 change no result** in these fights.
- **Step 11 changes no result**, because these ships are either exactly in line or 150 units apart.

### Measure the balance

Run every ship combination against every other one and save the results to a CSV file. The side that loses fewer ships wins, and a draw counts as half a win. The formations are ones a player is likely to try, not purely random ones:

- All 15 ship combinations have 100 formations each.
- Bulwarks are in front and the others 100 to 150 units behind. Without Bulwarks, Torpedo ships are in front of Railguns.
- Rows are evenly spaced, with varying width and side position. Fleets of one ship type may keep one or two ships behind.
- The enemy fleets are included as player formations.
- The sample is always the same, so that runs can be compared.

Report:

- the win rate of each ship type against the two others
- the average win rate of each ship combination, split by how it won: wipeout, clear, close or pyrrhic
- how many matchups are almost decided by the choice of ships

An option runs the same formations against the enemy fleets of the game instead, to check how hard each one is. For each enemy fleet, report:

- the share of formations that win
- the share that win and lose at most one ship
- which ship combinations win most often
- how often each ship type appears in winning formations

**Fragile wins.** Take formations that win, move one ship by one step (25 units) in each direction, and run them again. Report how often the win is lost. If it happens often, results will feel random to the player.

### Balance targets

First guesses, to be adjusted after playing:

- The triangle holds: each ship type beats the one it counters at least 90% of the time.
- The average win rate of every fleet is between 30 and 70%.
- The three fleets of a single ship type have the lowest win rates: they crush a few fleets and lose to the rest.
- The best fleets do not all rely on the same ship.
- Between mixed fleets, few battles are almost decided before they start.

For the enemy fleets, proposed and not confirmed:

- 15 to 25% of likely formations beat a normal fleet. Easier fleets can come first, harder ones later.
- Every fleet can also be beaten while losing at most one ship, because losses will carry over between fights.
- Every fleet can be beaten by at least three different ship combinations.

### What a win matrix can and cannot say

The fleet matrix in `Simulations/analysis.ipynb` is a good way to find broken numbers. Players of Mechabellum made a similar one, unit against unit, and the discussion around it shows how such a table can mislead. The same limits apply here.

| Limit | What it means for us |
|---|---|
| **It looks at one matchup at a time.** A unit that beats many others alone is not always the best in a real army. | Our matrix compares whole fleets, so it already includes some teamwork. A real run or match still asks for more: one fleet must face several different enemies. |
| **Beating a counter is not the same as being strong.** | 4 Railguns beat 4 Torpedo ships 99% of the time, but win only 46% on average. Read whole rows, not single cells. |
| **It ignores speed.** Winning slowly can be much worse than winning fast. | Ships cross once, so time matters even more. Also report how long the winner needs. |
| **It mixes killing and holding.** Some ships are useful because they absorb shots, not because they destroy enemies. | Report damage dealt and damage taken for each ship type, separately. |
| **It needs equal costs.** Their table matches armies of similar cost. | Every ship counts as one for now. Once ships have prices, compare fleets of equal price, not equal size. |
| **Placement can reverse a result.** | Each of our cells is an average over 100 formations. A cell near 50% can mean an even fight, or one decided by placement. |
| **The average treats every enemy as equally common.** | In the game, some fleets will appear more often. Once that is known, give them more weight. |

A good or bad cell is a reason to look closer, not a reason to change a stat.

### When there are more ship types

The full fleet matrix grows too fast. With fleets of 4 ships:

| Ship types | Different fleets | Matchups |
|---|---|---|
| 3 (now) | 15 | 105 |
| 6 | 126 | 7,875 |
| 12 (three ships and their nine branches) | 1,365 | 930,930 |

Larger fleets make it worse: with 10 ships and only 3 types, there are already 66 fleets. So, from the first subclass on:

1. **Keep the full fleet matrix for the three base ships only.**
2. **Add a ship matrix:** each type against each other type, at equal cost. With 12 types, that is 66 matchups. Use it to check counters, not overall strength. Grade each result by HP left, as well as win or loss.
3. **Use a fixed set of about 20 reference fleets** for overall strength. Swap one ship for the new type and see what changes.

These three points are proposals.

Simulation finds broken numbers. It does not tell us whether a fight is fun or readable; only playing does.

## To test later

Not part of the current steps. Ask before building.

### Large battles

Up to about 10 ships per side, with new enemy fleets. Run the same win matrix at 8 or 10 ships, on a fixed sample of ship combinations, since there are too many to test them all. Check:

- whether the triangle and the 30 to 70% range still hold, because explosions and focused fire count for more
- whether battles stay readable, and whether placing 10 ships is fun or a chore

### Subclasses

Each ship will choose between three branches: Veteran, or one of two subclasses. They are described in `DESIGN.md`, where names and effects are still proposals.

Test one pair at a time, starting with **Guardian against Reaver**: the clearest contrast, and the first test of a support ship. The open rule questions in `DESIGN.md` need an answer first.

For each branch, all at the same level:

1. **Same fleet, one ship changed.** Replace one ship with each of its three branches and compare win rates. All three should beat the base ship.
2. **A reason to exist.** Each branch should be the best choice in some fleets. Veteran should not be the best choice in most of them.
3. **The triangle still holds.** Each branch still beats the type its class counters, and still loses to the type that counters it.
4. **Placement changes.** The best positions for a subclass should differ from those of the base ship.

| Branch | Should do well | Should struggle |
|---|---|---|
| Reaver | Between two enemy ships | Against Torpedo ships, or with nobody beside it |
| Guardian | With allies close to it | Alone, or when explosions hit its tight group |
| Lancer | Against a few valuable ships | Against drones and many small ships |
| Flak | Against tight groups and drones | Against a few spread-out ships |
| Siege | Against Bulwarks close together | Against shields and spread-out ships |
| Carrier | In front of ships that need time to fire | Against Flak |

## Out of scope

Except where the roguelite run test needs them: XP, scrap, shops, levels and subclasses (see To test later), recruitment between battles, reserve ships, repairs, upgrades, kamikaze ships, active weapons, returning enemies, separate rear armor values, drones, shields that recharge or protect other ships, further ship types, final art and sound. The existing map can stay as a way into a battle but gets no new features.

Subclasses and new ship types come after these three are balanced and fun, in small and large battles.

## Instructions for the coding agent

- Read this file and `STATUS.md` before starting.
- Build only what is listed here. If a rule is missing or unclear, ask.
- Work on one item from the "Next" list in `STATUS.md` at a time, then stop so it can be tested.
- Update `STATUS.md` after each step. Do not change this file without approval.
