# Status

Last updated: 23 December 2026

Where the prototype stands. The rules and goals live in `PROTOTYPE.md`.

The first version of the prototype is built and playable. After the first playtest, combat felt too slow, so `PROTOTYPE.md` describes new rules. **The build has them all, with weapon shapes (step 7) replacing the rear guns (step 3).**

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

## What works now

**Navigation**
- The start menu opens **Map Test** or **Combat Test**.
- Clicking an enemy on the map also opens Combat Test.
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

**Data and visuals**
- Stats are in `Custom_Ressources/PrototypeShipData.gd`. Each ship has a list of weapons, so adding one of an existing type and shape needs no combat code. Shapes are in `Scenes/Battle/weapon_shape.gd`, used by both combat and the range display. `BATTLE_PACE` there multiplies all speeds and divides all reloads, in the game and in simulations.
- Current ship roster is Railgun / Torpedo / Bulwark.
- Player and enemy use different faction sprite paths.
- Railgun shots and volleys charge, fire, then land. Bullets leave at once. Torpedoes are drawn at their real position. HP arcs, numbers and explosions wait for the hit; damage timing in combat is unchanged.
- Shots use each faction's art: player rays are pink, enemy rays are yellow.
- `dark-nebula_nz` is darkened in battle (`BACKGROUND_BRIGHTNESS` in `Fight_node_2_portrait.gd`); the image is unchanged.
- Ship display is in `Scenes/Battle/ship_view.gd`, shots and explosions in `Scenes/Battle/battle_effects.gd`.

## Known problems

- 4 Torpedo ships win 56% on average (first of 15), while fleets of a single ship type should be near the bottom.
- Weapon readability is improved but still needs tuning per fleet.

**To check**
- Are projectile visuals readable enough at phone scale during busy fights, now that everything is twice as fast?

## Tests

Run after any change to combat rules or ship stats, from the project folder:

`godot --headless --path . --script res://Tests/reference_fights.gd`

The expected results for each step are in `PROTOTYPE.md`. The build is tested against the "Lighter torpedoes" column. Two fights were added to the original nine: B31 against B31, and T21 T31 against R31. Four more tests check that the shot that breaks a shield does not touch HP, that a Torpedo ship destroys a Bulwark before its volley, that one volley hits both sides, and that it only misses a Railgun exactly straight ahead. Every fight and example solution is tested at battle pace 0.75, 1 and 1.25.

If stats changed on purpose, update the expected results in the script and in `PROTOTYPE.md`.

To watch one battle against each fleet, at normal speed, after seeing the range of each ship:

`godot --path . --script res://Tests/watch_battles.gd`

## Simulation

From the project folder (about 30 seconds). Every ship combination fights every other one:

`godot --headless --path . --script res://Simulations/run_simulation.gd`

Then open `Simulations/analysis.ipynb` and Run All. Its three charts show whether the triangle works, whether any fleet is too strong or useless and how it wins (wipeout, clear, close or pyrrhic), and whether placement matters. The first cell explains how to compare two runs before and after a stat change.

With `-- --fleets`, it tests likely formations against the eight enemy fleets instead, to check how hard they are. The notebook does not show those results. Result files are not committed.

## Next

One at a time, stopping after each for testing. After steps 1 to 5, run the reference fights and compare them with that step's column in `PROTOTYPE.md`.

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
12. **Play all eight fleets, then tune.** Fill in the playtest table.

Then, to discuss before building: large battles of about 10 ships per side.

## Balance baseline

Measured on 23 December 2026 with the current ship stats. Both sides use likely formations (see `PROTOTYPE.md`). The side that loses fewer ships wins, and a draw counts as half a win. Each number is the win rate of the fleet on the left. The full charts are in `Simulations/analysis.ipynb`.

### One ship type against another

400 battles per pair. Target: 90% or more against the type it counters.

| Your fleet | Against 4 Railguns | Against 4 Torpedo ships | Against 4 Bulwarks |
|---|---|---|---|
| 4 Railguns | 50% | 98% | 1% |
| 4 Torpedo ships | 2% | 50% | 100% |
| 4 Bulwarks | 99% | 0% | 50% |

- On target: every type clearly beats the one it should.

### Average win rates

Against the 14 other ship combinations, with 100 battles per pair. Target: every fleet between 30 and 70%, and the fleets of a single ship type (in bold) at the bottom. "Before" is with the blind spot of the Bulwark's volley. The win rate is all wins plus half of the draws.

| Rank | Your fleet | Win rate | Before | Wipeout | Clear | Close | Pyrrhic | Draw |
|---|---|---|---|---|---|---|---|---|
| 1 | **4 Torpedo ships** | **56%** | 56% | 7% | 21% | 12% | 7% | 18% |
| 2 | 1 Railgun + 3 Torpedo ships | **56%** | 57% | 4% | 21% | 13% | 7% | 20% |
| 3 | 1 Railgun + 2 Torpedo ships + 1 Bulwark | **54%** | 55% | 2% | 12% | 13% | 13% | 29% |
| 4 | 3 Railguns + 1 Bulwark | **54%** | 55% | 7% | 16% | 10% | 11% | 18% |
| 5 | 2 Railguns + 2 Bulwarks | **54%** | 53% | 6% | 18% | 11% | 7% | 24% |
| 6 | 2 Railguns + 1 Torpedo ship + 1 Bulwark | **53%** | 57% | 2% | 14% | 12% | 12% | 28% |
| 7 | 2 Railguns + 2 Torpedo ships | **51%** | 54% | 2% | 17% | 12% | 9% | 21% |
| 8 | 3 Torpedo ships + 1 Bulwark | **51%** | 50% | 5% | 16% | 9% | 11% | 22% |
| 9 | 2 Torpedo ships + 2 Bulwarks | **50%** | 46% | 2% | 10% | 10% | 16% | 23% |
| 10 | 1 Railgun + 1 Torpedo ship + 2 Bulwarks | **47%** | 47% | 3% | 12% | 11% | 7% | 27% |
| 11 | **4 Bulwarks** | **47%** | 40% | 7% | 15% | 12% | 5% | 17% |
| 12 | 1 Railgun + 3 Bulwarks | **46%** | 44% | 8% | 13% | 11% | 4% | 20% |
| 13 | 1 Torpedo ship + 3 Bulwarks | **45%** | 40% | 5% | 11% | 10% | 7% | 22% |
| 14 | **4 Railguns** | **44%** | 48% | 9% | 13% | 6% | 11% | 12% |
| 15 | 3 Railguns + 1 Torpedo ship | **44%** | 49% | 4% | 12% | 7% | 11% | 20% |

- **Wipeout:** all 4 enemies destroyed, at most 1 ship lost. **Clear:** at least 2 more destroyed than lost. **Close:** 1 more. **Pyrrhic:** a win that cost 2 or 3 ships.
- Every fleet is in the target range.
- **Fleets of a single ship type are not all at the bottom:** 4 Torpedo ships are first, 4 Bulwarks 11th and 4 Railguns 14th.
- **Bulwarks now crush Railguns:** 4 Bulwarks wipe out 4 Railguns in 52% of battles, up from 23%.
- **Railguns are now the weakest ship:** 4 Railguns and 3 Railguns + 1 Torpedo ship are last.
- **Wipeouts are still uncommon:** at most 9% of the battles of any fleet. Most often, some ships cross the field alive.

### Does placement matter between mixed fleets?

| How often the favorite wins | Matchups, out of 66 |
|---|---|
| 50 to 65% (open) | 24 |
| 65 to 80% (advantage) | 20 |
| 80 to 90% (hard) | 13 |
| 90 to 100% (almost decided) | 9 |

- 14% of the matchups are almost decided before the battle starts, about the same as before.

## Playtest notes

| Date | Fleet | What happened | Did I want to retry? | Change to try |
|---|---|---|---|---|
| 2026-12-22 | Not noted (2 games) | Very slow start: the fleets approach and nothing happens. Torpedoes lack range and impact. | Not noted | Steps 1 to 6 |
| 2026-12-23 | 10 varied battles, watched | The Bulwark's front gun is too strong against Torpedo ships. The end drags a bit. | Not noted | Front gun damage back to 5, end delay 1 s |
| 2026-12-23 | A few manual fights, with shields | Bulwarks reach close range before Torpedo ships can kill them, then destroy them with the volley. | Not noted | Torpedo reload 1.25 s, narrower volley arcs |
| 2026-12-23 | Manual fight | The volley looks like it only fires on one side. The rules already hit both; only the display was misleading. | Not noted | Volley drawn on both sides, over the area it hits |
| 2026-12-23 | Manual fights and simulation results | Bulwarks rarely wipe out fleets, even those made mostly of Railguns. | Not noted | Volley reaches enemies almost straight ahead |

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
- The exact numbers for these changes are proposals, to be tuned by playing.
