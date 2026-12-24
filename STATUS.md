# Status

Last updated: 24 December 2026

Where the prototype stands. The rules and goals live in `PROTOTYPE.md`.

The first version of the prototype is built and playable. After the first playtest, combat felt too slow, so `PROTOTYPE.md` describes new rules. **The build has them all, with weapon shapes (step 7) replacing the rear guns (step 3).**

**Now:** the three ships are balanced against each other at 4 against 4. Two directions for the full game are being explored: a **roguelite run** and a **base battle**. The base battle, called **Crossfire** for now, is built and ready to playtest. Its rules are in `PROTOTYPE.md`.

## Build order

| Step | State |
|---|---|
| Distances and portrait layout | Done: 0.68 px per unit at 540 x 1200, single bottom tray |
| Railgun, Torpedo ship, Bulwark | Done in stats and scene flow |
| First combat rules | Done: all 9 original reference fights and 4 example solutions pass |
| Placement, Start, result, limit of 4 ships | Done |
| Retry | Done: restores exact setup snapshot |
| Enemy fleets | Done: eight, selectable in Combat Test |
| Headless simulation | Done: `Simulations/run_simulation.gd` saves a CSV, `Simulations/analysis.ipynb` plots it |
| Faster pace | Done (step 1), pace 1 confirmed |
| Bulwark front gun and own-lane volley | Done (step 2), to be playtested |
| Rear guns | Dropped: replaced by weapon shapes |
| Exploding torpedoes | Done (step 4), to be playtested |
| Free placement | Done (step 5), to be playtested |
| HP arc and damage numbers | Done (step 6), to be playtested |
| Weapon shapes | Done (step 7), to be playtested |
| Shields | Done (step 8), playtested |
| Torpedo timing | Done (step 9), to be playtested |
| Lighter torpedoes, volley display | Done (step 10), to be playtested |
| Volley without blind spot | Done (step 11), to be playtested |
| Faster, wider Railgun | Done (step 12), to be playtested |
| Weaker shield | Done (step 13), playtested |
| Faster torpedoes | Done (step 14), to be playtested |
| Crossfire (base battle test) | Built (Base 1 and Base 2), **to be playtested** |
| Roguelite run test | To do after it (Run 1 and Run 2) |
| Difficulty of the eight enemy fleets | On hold (steps 15 to 18) |
| Large battles | On hold (step 19) |
| Subclasses | Later, after large battles |

## What works now

**Navigation**
- The start menu opens **Combat Test** or **Crossfire Test**. **Roguelite Test** is listed but disabled until it is built.
- The old map is no longer in the menu. Its files are kept.
- Project window is now configured for a portrait baseline (540x1200) with stretch enabled.

**Setup**
- Portrait layout: top bar (fleet selector, Menu), full-width battlefield, ship tray and Start at the bottom.
- Ships are dragged straight from the tray to anywhere in the player zone, up to 4. Positions snap to 25 units and ships stay 100 units apart (`Scenes/Battle/placement.gd`).
- An invalid position turns the ship and its range red. Dropping there, or in the middle of the field, returns the ship to where it came from. Dropping it on the tray or the top bar removes it.
- Dragging or tapping a ship shows its attack range and circles the enemies it will sweep past. Tapping elsewhere hides it.
- The enemy formation is visible.
- One of eight enemy fleets can be selected. Each is named after its ships.

**Battle**
- Each ship type fires first at the type it counters, when one is in range (`priority` in the ship data).
- Torpedo ships have a shield that absorbs damage before HP. Railguns do double damage to it, torpedoes half (`shield` and `shield_multiplier` in the ship data).
- Combat rules live in `Scenes/Battle/combat_sim.gd`, with no nodes or graphics. The game only displays what it reports.
- Fixed steps of 1/60 s, with damage applied simultaneously.
- Distances are now simulated in combat units and rendered with one scale factor.
- Once no more shots are possible, survivors fly on for 1 s (`END_DELAY`), then the result opens.
- The "End of battle" window shows enemies destroyed, enemies survived and player HP left (including ships that crossed), with Retry.
- Torpedoes are part of combat: they follow their target at 400 units/s and explode. If the target is gone, they fly on to where it was last seen and explode there.
- All ships share one speed (`SHIP_SPEED` in the ship data), so each fleet keeps its formation.
- HP is an arc behind the ship, shown from the first damage. In setup, selecting a ship shows its HP and shield.
- Shields use each faction's art. They flash when hit, fade as they weaken and fold away when they break.
- A Bulwark's volley lights up both side arcs, over the exact area it hits.
- Damage numbers float up from the ship that was hit; bigger hits get bigger numbers. Damage to a shield is blue.
- Retry returns to setup with the exact same recruited/placed ships and selected fleet.

**Crossfire**
- Waves, bases and enemy changes are in `Scenes/Battle/crossfire_match.gd`, with no graphics. Combat is the same `combat_sim.gd`.
- The screen is `Scenes/Maps/crossfire.gd`. It extends the Combat Test screen, so changes to one can affect the other.
- Both bases are HP bars along the back edges. The faint ships in each zone are the next wave.
- The player moves ships freely, and drags one from the tray onto another to swap it: one per wave.
- The enemy's change is circled and announced one wave ahead.
- Time between waves (20 or 10 s) is chosen before Start. Pause works at any time, and ships can be moved during a pause.
- Retry restores the starting formation and enemy fleet.

**Data and visuals**
- Stats are in `Custom_Ressources/PrototypeShipData.gd`. Each ship has a list of weapons, so adding one of an existing type and shape needs no combat code. Shapes are in `Scenes/Battle/weapon_shape.gd`, used by both combat and the range display. `BATTLE_PACE` there multiplies all speeds and divides all reloads, in the game and in simulations.
- Current ship roster is Railgun / Torpedo / Bulwark.
- Player and enemy use different faction sprite paths.
- Railgun shots and volleys charge, fire, then land. Bullets leave at once. Torpedoes are drawn at their real position. HP arcs, numbers and explosions wait for the hit; damage timing in combat is unchanged.
- Shots use each faction's art: player rays are pink, enemy rays are yellow.
- `dark-nebula_nz` is darkened in battle (`BACKGROUND_BRIGHTNESS` in `Fight_node_2_portrait.gd`); the image is unchanged.
- Ship display is in `Scenes/Battle/ship_view.gd`, shots and explosions in `Scenes/Battle/battle_effects.gd`.

## Known problems

- Railguns with Bulwarks are a bit too strong together (59% on average). To watch, not to fix yet.
- Wins are costly: 36% of them lose 2 or 3 ships, and about 23% of battles are draws. This matters because losses will carry over between fights.
- Weapon readability is improved but still needs tuning per fleet.

**To check**
- Are projectile visuals readable enough at phone scale during busy fights, now that everything is twice as fast?

## Tests

Run after any change to combat rules or ship stats, from the project folder:

`godot --headless --path . --script res://Tests/reference_fights.gd`

The expected results for each step are in `PROTOTYPE.md`. The build is tested against the "Faster Railguns" column, which steps 13 and 14 do not change. Two fights were added to the original nine: B31 against B31, and T21 T31 against R31. Four more tests check that the shot that breaks a shield does not touch HP, that a Torpedo ship destroys a Bulwark before its volley, that one volley hits both sides, and that it only misses a Railgun exactly straight ahead. Every fight and example solution is tested at battle pace 0.75, 1 and 1.25.

For the Crossfire rules (about 30 seconds):

`godot --headless --path . --script res://Tests/crossfire_tests.gd`

If stats changed on purpose, update the expected results in the script and in `PROTOTYPE.md`.

To watch one battle against each fleet, at normal speed, after seeing the range of each ship:

`godot --path . --script res://Tests/watch_battles.gd`

## Simulation

From the project folder (about 30 seconds). Every ship combination fights every other one:

`godot --headless --path . --script res://Simulations/run_simulation.gd`

Then open `Simulations/analysis.ipynb` and Run All. Its three charts show whether the triangle works, how every fleet does against every other one (a win matrix), and whether placement matters. The first cell explains how to compare two runs before and after a stat change.

For Crossfire, `res://Simulations/run_crossfire.gd` prints the base damage between fleets and the results of full matches. Add `-- --interval=10` to change the time between waves. It is slow in one go: run `--table`, `--fixed` and `--changing` at the same time (about a minute each).

With `-- --fleets`, the first simulation tests likely formations against the eight enemy fleets instead, to check how hard they are. The notebook does not show those results. Result files are not committed.

## Next

One at a time, stopping after each for testing. Combat Test and its reference fights must keep working after every step.

### Now: playtest Crossfire

- ~~**Base 1. Simulate it.**~~ Done. ~~Add waves and bases to the headless simulation, using the same combat code. Compare with the table in `PROTOTYPE.md`, at 10 and 20 s between waves.~~ The numbers match.
- **Base 2. Make it playable.** Built, waiting for a playtest. Play at least three matches at each interval, then fill in the table below.
- **Then decide:** if it is fun, discuss scrap and buying ships before building them. If not, go to the roguelite run test.

| Date | Enemy fleet | Interval | Waves played | Did I change my formation? | Was it fun to watch? | Another match at once? |
|---|---|---|---|---|---|---|
| | | | | | | |

### After that: roguelite run test

- **Run 1. Simulate runs of five fights,** with and without repairs.
- **Run 2. Make it playable,** with one choice screen and no map.

### On hold: balancing Combat Test

Steps 15 to 19 come back once a direction is chosen. In a base battle or a run, ships and HP lost matter more than a simple win rate.

### All steps so far

1. ~~**Pace.**~~ Done. Pace 1 feels right.
2. ~~**Bulwark.**~~ Built, waiting for a playtest.
3. ~~**Rear guns.**~~ Dropped, replaced by weapon shapes.
4. ~~**Torpedoes.**~~ Built, waiting for a playtest.
5. ~~**Placement.**~~ Built, waiting for a playtest.
6. ~~**Feedback.**~~ Built, waiting for a playtest.
7. ~~**Weapon shapes.**~~ Built, waiting for a playtest.
8. ~~**Shields.**~~ Done.
9. ~~**Torpedo timing.**~~ Built, waiting for a playtest.
10. ~~**Lighter torpedoes.**~~ Built, waiting for a playtest.
11. ~~**Volley blind spot.**~~ Built, waiting for a playtest.
12. ~~**Faster Railguns.**~~ Built, waiting for a playtest.
13. ~~**Weaker shield.**~~ Done.
14. ~~**Faster torpedoes.**~~ Built, waiting for a playtest.
15. **Measure how hard each enemy fleet is.** Run the simulation with `-- --fleets` and show the results in the notebook. For each fleet: the share of formations that win, and the share that win losing at most one ship.
16. **Play all eight fleets.** Up to five tries each. Fill in the table under Playtest plan for the enemy fleets.
17. **Tune the enemy formations,** not the ships. Compare steps 15 and 16, change one fleet at a time, then run step 15 again. Proposed target: 15 to 25% of formations beat a normal fleet.
18. **Check for fragile wins.** Move one ship by 25 units in winning formations and see how often the win is lost.
19. **Large battles.** First the win matrix at 8 or 10 ships per side, then a few battles by hand.

Do not change the stats of the three ships during steps 15 to 18, unless a playtest shows a clear problem.

Later, to discuss before building: subclasses, starting with Guardian against Reaver (see `PROTOTYPE.md`, To test later).

## Playtest plan for the enemy fleets

For steps 15 and 16. One row per enemy fleet. The first two columns come from step 15, the others from playing.

| Enemy fleet | Formations that win | Win losing at most 1 ship | Tries before my first win | Ships lost in my best win | Did I know why I lost? | Did I want to retry? |
|---|---|---|---|---|---|---|
| 4 Railguns | | | | | | |
| 4 Torpedo ships | | | | | | |
| 4 Bulwarks | | | | | | |
| 2 Bulwarks + 2 Railguns | | | | | | |
| 2 Bulwarks + 2 Torpedo ships | | | | | | |
| 1 Bulwark + 3 Railguns | | | | | | |
| 2 Torpedo ships + 2 Railguns | | | | | | |
| 2 Bulwarks + 1 Railgun + 1 Torpedo ship | | | | | | |

**How to read it**

| What you see | What to do |
|---|---|
| Few formations win, and it felt unfair | Make the formation easier |
| Few formations win, but you found one and enjoyed it | Keep it, as a harder fight for later in a run |
| Many formations win, and you won at the first try | Make the formation harder, or use it early in a run |
| You lost without knowing why | Improve what the screen shows before changing numbers |
| You win, but always lose 2 or 3 ships | Look for the ship that causes it, then try the formation wider or further back |

**Also watch for**

- Does moving one ship change the result in a way you expected?
- Do you always use the same ships? The simulation says Railguns with Bulwarks are the safest choice.
- Are torpedoes, volleys and damage numbers readable when all eight ships fire?
- Does the end of a battle still drag?

## Balance baseline

Measured on 23 December 2026 with the current ship stats. Both sides use likely formations (see `PROTOTYPE.md`). The side that loses fewer ships wins, and a draw counts as half a win. Each number is the win rate of the fleet on the left. The full charts are in `Simulations/analysis.ipynb`.

### One ship type against another

400 battles per pair. Target: 90% or more against the type it counters.

| Your fleet | Against 4 Railguns | Against 4 Torpedo ships | Against 4 Bulwarks |
|---|---|---|---|
| 4 Railguns | 50% | 99% | 2% |
| 4 Torpedo ships | 1% | 50% | 99% |
| 4 Bulwarks | 98% | 1% | 50% |

- On target: every type clearly beats the one it should.

### Average win rates

Against the 14 other ship combinations, with 100 battles per pair. Target: every fleet between 30 and 70%, and the fleets of a single ship type (in bold) at the bottom. "Before" is with the 1.25 s torpedo reload. The win rate is all wins plus half of the draws.

| Rank | Your fleet | Win rate | Before | Wipeout | Clear | Close | Pyrrhic | Draw |
|---|---|---|---|---|---|---|---|---|
| 1 | 3 Railguns + 1 Bulwark | **59%** | 59% | 10% | 18% | 10% | 11% | 17% |
| 2 | 2 Railguns + 2 Bulwarks | **57%** | 58% | 7% | 18% | 12% | 8% | 23% |
| 3 | 2 Railguns + 1 Torpedo ship + 1 Bulwark | **55%** | 55% | 2% | 13% | 8% | 18% | 27% |
| 4 | 1 Railgun + 2 Torpedo ships + 1 Bulwark | **55%** | 54% | 1% | 9% | 8% | 21% | 32% |
| 5 | 3 Torpedo ships + 1 Bulwark | **50%** | 49% | 5% | 8% | 5% | 18% | 26% |
| 6 | 1 Railgun + 3 Torpedo ships | **49%** | 49% | 4% | 9% | 6% | 18% | 23% |
| 7 | 2 Torpedo ships + 2 Bulwarks | **49%** | 48% | 2% | 8% | 7% | 19% | 27% |
| 8 | 1 Railgun + 3 Bulwarks | **49%** | 50% | 8% | 13% | 11% | 6% | 22% |
| 9 | **4 Torpedo ships** | **48%** | 47% | 6% | 9% | 4% | 20% | 20% |
| 10 | 2 Railguns + 2 Torpedo ships | **48%** | 47% | 2% | 12% | 8% | 15% | 23% |
| 11 | 1 Railgun + 1 Torpedo ship + 2 Bulwarks | **48%** | 49% | 3% | 10% | 10% | 11% | 28% |
| 12 | **4 Bulwarks** | **47%** | 49% | 6% | 14% | 11% | 7% | 18% |
| 13 | 3 Railguns + 1 Torpedo ship | **46%** | 46% | 6% | 10% | 6% | 15% | 18% |
| 14 | **4 Railguns** | **46%** | 46% | 11% | 13% | 4% | 12% | 13% |
| 15 | 1 Torpedo ship + 3 Bulwarks | **43%** | 44% | 5% | 9% | 9% | 9% | 24% |

- **Wipeout:** all 4 enemies destroyed, at most 1 ship lost. **Clear:** at least 2 more destroyed than lost. **Close:** 1 more. **Pyrrhic:** a win that cost 2 or 3 ships.
- Every fleet is in the target range.
- **Fleets of a single ship type:** 4 Torpedo ships are 9th, 4 Bulwarks 12th (they were 6th) and 4 Railguns 14th. All win less than half of their battles.
- **Railguns with Bulwarks are still the strongest mix,** at 59%. The three best fleets all have both.
- **The weakest fleets are close to each other:** 3 Railguns + 1 Torpedo ship, 4 Railguns and 1 Torpedo ship + 3 Bulwarks, at 43 to 46%.
- **Wipeouts:** at most 11% of the battles of any fleet. Most often, some ships cross the field alive.

### Does placement matter between mixed fleets?

| How often the favorite wins | Matchups, out of 66 |
|---|---|
| 50 to 65% (open) | 24 |
| 65 to 80% (advantage) | 24 |
| 80 to 90% (hard) | 11 |
| 90 to 100% (almost decided) | 7 |

- 11% of the matchups are almost decided before the battle starts, as before.
- Most of these are Railguns with Bulwarks against a mixed fleet that has no Bulwark. For example, 3 Railguns + 1 Bulwark beat 1 Railgun + 3 Torpedo ships 95% of the time.

### What these numbers do not say

- **How hard the game is.** They compare fleets with each other, while a player sees the enemy and adapts. Steps 15 and 16 answer that.
- **Whether it holds in large battles.** That is step 19.
- **Whether it holds in a base battle.** With 10 s between waves, survivors meet the next wave and some winners change.
- **Which ship is best.** The matrix shows neither how fast a fleet wins, nor which ships kill and which absorb shots. See "What a win matrix can and cannot say" in `PROTOTYPE.md`.

## Playtest notes

| Date | Fleet | What happened | Did I want to retry? | Change to try |
|---|---|---|---|---|
| 2026-12-22 | Not noted (2 games) | Very slow start: the fleets approach and nothing happens. Torpedoes lack range and impact. | Not noted | Steps 1 to 6 |
| 2026-12-23 | 10 varied battles, watched | The Bulwark's front gun is too strong against Torpedo ships. The end drags a bit. | Not noted | Front gun damage back to 5, end delay 1 s |
| 2026-12-23 | A few manual fights, with shields | Bulwarks reach close range before Torpedo ships can kill them, then destroy them with the volley. | Not noted | Torpedo reload 1.25 s, narrower volley arcs |
| 2026-12-23 | Manual fight | The volley looks like it only fires on one side. The rules already hit both; only the display was misleading. | Not noted | Volley drawn on both sides, over the area it hits |
| 2026-12-23 | Manual fights and simulation results | Bulwarks rarely wipe out fleets, even those made mostly of Railguns. | Not noted | Volley reaches enemies almost straight ahead |
| 2026-12-23 | 8 battles, watched | Railguns struggle against Torpedo ships, for example 2 Railguns + 2 Bulwarks against 4 Torpedo ships. | Not noted | Railgun reload 1.25 s, cone 35 degrees |
| 2026-12-23 | 5 battles with 1 to 4 Railguns, watched | Railguns are now too strong and wipe out too much. The fire rate looks like the cause. | Not noted | Railgun reload 1.4 s, then cone 30 degrees |
| 2026-12-23 | With the weaker shield | Bulwarks are a bit too strong. | Not noted | Torpedo reload 1.1 s |

## Decisions

- 2026-12-22: Mobile is the target platform.
- 2026-12-22: Balancing by headless simulation is a goal of the prototype.
- 2026-12-22: The player grid has 3 rows.
- 2026-12-22: Bulwark and Broadsider merged into one ship with front armor and side guns only. Torpedo ship added as its counter.
- 2026-12-22: Portrait layout with a single ship tray instead of inventory and recruitment panels.
- 2026-12-22: Project display baseline set to portrait 540x1200 with stretch mode/aspect for phone-like testing.
- 2026-12-22: Speeds and reloads are made faster instead of shortening the starting gap, which stays at 1000 units so that large battles are not crowded.
- 2026-12-22: The Bulwark gets a weak long-range front gun, and its volley also hits its own lane.
- 2026-12-22: Every ship can fire behind it at short range.
- 2026-12-22: Torpedoes get a longer range and an explosion.
- 2026-12-22: Free placement replaces the grid.
- 2026-12-22: HP arc and damage numbers will be tested.
- 2026-12-22: Battle pace stays at 1.
- 2026-12-22: All ships move at the same speed and keep their formation. 80 units/s is a proposal.
- 2026-12-22: Steps 2, 4 and 5 built together, before the rear guns.
- 2026-12-23: Each weapon gets its own shape. This replaces the rear guns for every ship, and the Bulwark's volley no longer hits its own lane.
- 2026-12-23: Eight new enemy fleets named after their ships, with Bulwarks in front and three fleets of a single ship type.
- 2026-12-23: Simulations use likely player formations instead of the old grid or random positions.
- 2026-12-23: The Bulwark's front gun goes back from 8 to 5 damage.
- 2026-12-23: Balance goals: every fleet between 30 and 70%, fleets of a single ship type at the bottom, with hard counters.
- 2026-12-23: Each ship fires first at the type it counters: Railgun at Torpedo ship, Torpedo ship at Bulwark, Bulwark at Railgun.
- 2026-12-23: Torpedo ships get a shield. Railguns are strong against shields and weak against armor; torpedoes ignore armor and are weak against shields.
- 2026-12-23: With the shield, torpedo range goes from 500 to 400, torpedo reload from 1.5 to 2 s, and Bulwark HP from 200 to 150.
- 2026-12-23: A Torpedo ship should land two torpedoes on a Bulwark before its volley can fire. Torpedo reload goes from 2 to 1.25 s, and the Bulwark's side arcs from 45 to 30 degrees.
- 2026-12-23: Balance results separate wipeouts, clear, close and pyrrhic wins.
- 2026-12-23: Torpedo damage goes from 100 to 75 and Railgun HP from 70 to 80, so that a Railgun survives one torpedo. Two still destroy a Bulwark.
- 2026-12-23: The Bulwark's side arcs start at the ship itself instead of 50 units away. Two thirds of the Railguns that survived 4 Bulwarks were in that blind spot.
- 2026-12-23: Railgun reload goes from 1.5 to 1.25 s and its cone from 25 to 35 degrees either side.
- 2026-12-23: Railgun reload goes up to 1.4 s and its cone back to 30 degrees, because 1.25 s and 35 degrees were too strong.
- 2026-12-23: The Torpedo ship's shield goes from 60 to 25, because 4 Torpedo ships were too strong for a fleet of a single ship type.
- 2026-12-23: Torpedo reload goes from 1.25 to 1.1 s, because Bulwarks were a bit too strong. Lower Bulwark HP was rejected: two torpedoes would still be needed.
- 2026-12-23: The three ships look balanced. Next come the enemy fleets, then large battles, then subclasses. The order is a proposal.
- 2026-12-24: Two directions are explored: a roguelite run and a base battle. The base battle test comes first.
- 2026-12-24: The base battle is called Crossfire for now. Waves launch every 20 s, bases have 150 HP, the player changes one ship per wave and the enemy one every two waves.
- 2026-12-24: In the base battle, ships keep crossing without stopping, so that advantages do not pile up.
- 2026-12-24: The fleet matrix is kept, but it will not grow with every new ship type. What replaces it is a proposal.
- The exact numbers for these changes are proposals, to be tuned by playing.
