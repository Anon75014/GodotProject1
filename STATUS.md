# Status

Last updated: 23 December 2026

Where the prototype stands. The rules and goals live in `PROTOTYPE.md`.

The first version of the prototype is built and playable. After the first playtest, combat felt too slow, so `PROTOTYPE.md` describes new rules. **The build has them all, with weapon shapes (step 7) replacing the rear guns (step 3).** One rule differs: every ship flies at 80 units/s, instead of 70 / 90 / 80. `PROTOTYPE.md` still has the old speeds.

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
| Long-range exploding torpedoes | Done (step 4), to be playtested |
| Free placement | Done (step 5), to be playtested |
| HP arc and damage numbers | Done (step 6), to be playtested |
| Weapon shapes | Done (step 7), to be playtested |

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
- Combat rules live in `Scenes/Battle/combat_sim.gd`, with no nodes or graphics. The game only displays what it reports.
- Fixed steps of 1/60 s, with damage applied simultaneously.
- Distances are now simulated in combat units and rendered with one scale factor.
- Once no more shots are possible, survivors fly on for 2.5 s (`END_DELAY`), then the result opens.
- The "End of battle" window shows enemies destroyed, enemies survived and player HP left (including ships that crossed), with Retry.
- Torpedoes are part of combat: they follow their target at 400 units/s and explode. If the target is gone, they fly on to where it was last seen and explode there.
- All ships share one speed (`SHIP_SPEED` in the ship data), so each fleet keeps its formation.
- HP is an arc behind the ship, shown from the first damage. In setup, selecting a ship shows its HP.
- Damage numbers float up from the ship that was hit; bigger hits get bigger numbers.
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

- Bulwarks are too hard to beat without Torpedo ships. Worst case: 4 Bulwarks, beaten by 2% of likely formations.
- Weapon readability is improved but still needs tuning per fleet.

**To check**
- Are projectile visuals readable enough at phone scale during busy fights, now that everything is twice as fast?

## Tests

Run after any change to combat rules or ship stats, from the project folder:

`godot --headless --path . --script res://Tests/reference_fights.gd`

The expected results for each step are in `PROTOTYPE.md`. The build is tested against the "Weapon shapes" column. Two fights were added to the original nine: B31 against B31, and T21 T31 against R31. Every fight and example solution is tested at battle pace 0.75, 1 and 1.25.

If stats changed on purpose, update the expected results in the script and in `PROTOTYPE.md`.

To watch one battle against each fleet, at normal speed, after seeing the range of each ship:

`godot --path . --script res://Tests/watch_battles.gd`

## Simulation

From the project folder (about 40 seconds; the options are listed at the top of the script):

`godot --headless --path . --script res://Simulations/run_simulation.gd`

Then open `Simulations/analysis.ipynb`, set `RESULTS`, and Run All. The first cell explains how to compare two runs before and after a stat change. Result files are not committed.

## Next

One at a time, stopping after each for testing. After steps 1 to 5, run the reference fights and compare them with that step's column in `PROTOTYPE.md`.

1. ~~**Pace.**~~ Done. Pace 1 feels right.
2. ~~**Bulwark.**~~ Built, waiting for a playtest.
3. ~~**Rear guns.**~~ Dropped, replaced by weapon shapes.
4. ~~**Torpedoes.**~~ Built, waiting for a playtest.
5. ~~**Placement.**~~ Built, waiting for a playtest.
6. ~~**Feedback.**~~ Built, waiting for a playtest.
7. ~~**Weapon shapes.**~~ Built, waiting for a playtest.
8. **Play all eight fleets, then tune.** Fill in the playtest table.

Then, to discuss before building: large battles of about 10 ships per side.

## Balance baseline

### Likely formations against the current fleets

Share of formations that destroy every enemy: 1,500 likely player formations, 100 for each of the 15 ship combinations (see `PROTOTYPE.md`). About two thirds of them contain any given ship.

| Enemy fleet | All formations | Best combination | Wins using Railgun | Torpedo ship | Bulwark |
|---|---|---|---|---|---|
| 4 Railguns | 13.5% | RRRB: 38% | 78% | 38% | 85% |
| 4 Torpedo ships | 43.1% | RRRT: 89% | 85% | 68% | 47% |
| 4 Bulwarks | 1.9% | TTTT: 28% | 0% | 100% | 0% |
| 2 Bulwarks + 2 Railguns behind | 6.0% | TTBB: 38% | 23% | 99% | 100% |
| 2 Bulwarks + 2 Torpedo ships behind | 30.4% | TTTT: 94% | 46% | 100% | 48% |
| 1 Bulwark + 3 Railguns behind | 14.5% | TTBB: 52% | 39% | 91% | 100% |
| 2 Torpedo ships + 2 Railguns behind | 21.7% | RRRR: 64% | 93% | 44% | 70% |
| 2 Bulwarks + 1 Railgun + 1 Torpedo ship behind | 5.2% | TTTB: 30% | 24% | 100% | 95% |

- **4 Bulwarks is too strong.** Only 4 Torpedo ships beat it.
- **Torpedo ships are in 91 to 100% of wins against every fleet with a Bulwark.** Nothing else breaks Bulwarks reliably.
- Going all in does not pay off for the player: on average over the fleets, 4 Railguns win 23%, 4 Torpedo ships 21%, 4 Bulwarks 4%. The best combination, 2 Torpedo ships + 2 Bulwarks, wins 27%.
- One formation of 1,500 beats 7 of the 8 fleets; none beats all 8.

### Weapon shapes, old fleets

These fleets and the old grid are no longer used, so the numbers cannot be compared with the table above. Snipers was 4 Railguns, Wall 3 Bulwarks, Torpedoes 3 Torpedo ships with a Bulwark behind, and Mixed one ship of each type.

Share of formations that destroy every enemy. The same 3,000 formations per fleet were tested before and after.

| Fleet | Grid before | Grid after | Free before | Free after |
|---|---|---|---|---|
| Snipers | 23.9% | 20.1% | 16.1% | 10.3% |
| Wall | 1.3% | 3.1% | 1.2% | 4.2% |
| Torpedoes | 15.3% | 10.2% | 6.1% | 11.5% |
| Mixed | 32.4% | 32.4% | 21.4% | 29.4% |

- **Bulwarks are still in 99% of wins against Snipers**, before and after. The wider Railgun reach did not change that.
- **Torpedo ships are in 98 to 100% of wins against Wall and Torpedoes.**
- Every fleet can be beaten by at least 3 ship combinations.

### Older results, before weapon shapes

From a separate throwaway simulation of the rules in `PROTOTYPE.md`, using 4 player ships on the old 5 x 3 grid. All 110,565 possible formations were tested at each step. The Godot simulation should give similar numbers.

Checked after step 1 on the fixed sample of 12,000 battles: no win was gained or lost. HP or enemies destroyed changed slightly in 47 battles, probably because ships now move twice as far per 1/60 s step.

Share of formations that destroy every enemy:

| Fleet | Current build and step 1 | Step 2 | Step 3 | Step 4 |
|---|---|---|---|---|
| Snipers | 15.6% | 26.2% | 26.2% | 24.3% |
| Wall | 4.5% | 4.9% | 10.1% | 6.4% |
| Torpedoes | 3.7% | 4.3% | 7.1% | 12.9% |
| Mixed | 4.4% | 11.5% | 17.5% | 25.9% |
| Formations that beat all four | 2 | 2 | 38 | 6 |

Details after step 4:

| Fleet | Ship combinations that can do it | Wins using Railgun | Torpedo ship | Bulwark |
|---|---|---|---|---|
| Snipers | 12 of 15 | 81% | 59% | 100% |
| Wall | 8 of 15 | 23% | 93% | 77% |
| Torpedoes | 15 of 15 | 93% | 84% | 58% |
| Mixed | 15 of 15 | 71% | 90% | 85% |

- No ship is needed against every fleet, and the triangle holds.
- **Fights get easier overall.** If the fleets feel too easy, change the enemy formations before the ship stats.
- **Watch the Bulwark:** nearly every win against Snipers uses one (99% before these changes, about 100% after). A wider Railgun reach is the first thing to try.
- These numbers say nothing about free placement; see below.

Steps 1, 2, 4 and 5, **no rear guns, before all ships shared one speed**, samples of 3,000 formations:

| Fleet | Old grid | Free positions |
|---|---|---|
| Snipers | 24.7% | 16.0% |
| Wall | 2.6% | 2.1% |
| Torpedoes | 12.6% | 4.9% |
| Mixed | 24.7% | 7.8% |

- Free positions are drawn at random, so a lower rate means careless placement is punished more, not that the fleets are harder for a player who aims.
- With rear guns added in a separate copy, samples of 6,000 formations matched the tables above for steps 2, 3 and 4.

## Playtest notes

| Date | Fleet | What happened | Did I want to retry? | Change to try |
|---|---|---|---|---|
| 2026-12-22 | Not noted (2 games) | Very slow start: the fleets approach and nothing happens. Torpedoes lack range and impact. | Not noted | Steps 1 to 6 |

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
- The exact numbers for these changes are proposals, to be tuned by playing.
