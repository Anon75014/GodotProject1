# Balance

How ship and weapon numbers are tuned, with evidence and not only by feel. The current stats are in [COMBAT.md](COMBAT.md#ships).

Simulation finds broken numbers. It does not tell us whether a fight is fun or readable; only playing does.

## Built now

### Targets

- The triangle holds: each ship type beats the one it counters. [Decided] At least 90% of the time. [Proposed]
- The average win rate of every fleet is between 30 and 70%. [Decided]
- The three fleets of a single ship type have the lowest win rates: they crush a few fleets and lose to the rest. [Decided]
- The best fleets do not all rely on the same ship. [Proposed]
- Between mixed fleets, few battles are almost decided before they start. [Proposed]

### How we measure

Tables between `generated` comments are written by `Simulations/update_docs.gd`, from the code and the latest results. Do not edit them by hand.

Simulations run in Godot without graphics, with the same combat code and ship data as the game. The commands are in the [README](../README.md#commands). Results are CSV files in `Simulations/results`, which are not committed. `Simulations/analysis.ipynb` draws three charts from them: the triangle, the win matrix, and whether placement matters.

Every fleet of 4 ships fights every other one. The side that loses fewer ships wins, and a draw counts as half a win. This definition is only for balancing; what the player calls winning depends on the mode. The formations are ones a player is likely to try, not purely random ones:

- All 15 ship combinations have 100 formations each.
- Bulwarks are in front and the others 100 to 150 units behind. Without Bulwarks, Torpedo ships are in front of Railguns.
- Rows are evenly spaced, with varying width and side position. Fleets of one ship type may keep one or two ships behind.
- The enemy fleets are included as player formations.
- The sample is always the same, so that runs can be compared.

### Results: one ship type against another

400 battles per pair. Each number is the win rate of the fleet on the left.

<!-- generated: triangle -->
Measured on 2026-12-24.

| Your fleet | Against 4 Railguns | Against 4 Torpedo ships | Against 4 Bulwarks |
|---|---|---|---|
| 4 Railguns | 50% | 99% | 2% |
| 4 Torpedo ships | 1% | 50% | 99% |
| 4 Bulwarks | 98% | 1% | 50% |
<!-- end -->

### Results: average win rates

Against the 14 other ship combinations, with 100 battles per pair. Fleets of a single ship type are in bold. The win rate is all wins plus half of the draws.

<!-- generated: fleets -->
Measured on 2026-12-24.

| Rank | Your fleet | Win rate | Wipeout | Clear | Close | Pyrrhic | Draw |
|---|---|---|---|---|---|---|---|
| 1 | 3 Railguns + 1 Bulwark | **59%** | 11% | 19% | 10% | 11% | 17% |
| 2 | 2 Railguns + 2 Bulwarks | **57%** | 7% | 18% | 12% | 8% | 23% |
| 3 | 2 Railguns + 1 Torpedo ship + 1 Bulwark | **55%** | 2% | 13% | 8% | 18% | 27% |
| 4 | 1 Railgun + 2 Torpedo ships + 1 Bulwark | **55%** | 1% | 9% | 8% | 21% | 32% |
| 5 | 3 Torpedo ships + 1 Bulwark | **50%** | 5% | 9% | 5% | 18% | 26% |
| 6 | 1 Railgun + 3 Torpedo ships | **49%** | 4% | 9% | 6% | 18% | 23% |
| 7 | 2 Torpedo ships + 2 Bulwarks | **49%** | 2% | 8% | 7% | 19% | 27% |
| 8 | 1 Railgun + 3 Bulwarks | **49%** | 8% | 13% | 11% | 6% | 22% |
| 9 | **4 Torpedo ships** | **49%** | 6% | 9% | 4% | 20% | 20% |
| 10 | 2 Railguns + 2 Torpedo ships | **48%** | 2% | 12% | 8% | 15% | 23% |
| 11 | 1 Railgun + 1 Torpedo ship + 2 Bulwarks | **48%** | 3% | 10% | 10% | 11% | 28% |
| 12 | **4 Bulwarks** | **47%** | 6% | 14% | 11% | 7% | 18% |
| 13 | 3 Railguns + 1 Torpedo ship | **46%** | 6% | 10% | 6% | 15% | 19% |
| 14 | **4 Railguns** | **46%** | 11% | 13% | 4% | 11% | 13% |
| 15 | 1 Torpedo ship + 3 Bulwarks | **43%** | 5% | 9% | 9% | 9% | 24% |
<!-- end -->

- **Wipeout:** all 4 enemies destroyed, at most 1 ship lost. **Clear:** at least 2 more destroyed than lost. **Close:** 1 more. **Pyrrhic:** a win that cost 2 or 3 ships.
- **Every fleet is in the target range.** The three single-type fleets all win less than half of their battles, but some mixed fleets are weaker.
- **Railguns with Bulwarks are the strongest mix.** The three best fleets all have both.
- **Wipeouts are rare.** Most often, some ships cross the field alive.

### Results: does placement matter between mixed fleets?

<!-- generated: placement -->
Measured on 2026-12-24.

| How often the favorite wins | Matchups, out of 66 |
|---|---|
| 50 to 65% (open) | 24 (36%) |
| 65 to 80% (advantage) | 24 (36%) |
| 80 to 90% (hard) | 11 (17%) |
| 90 to 100% (almost decided) | 7 (11%) |
<!-- end -->

Most of the almost decided matchups are Railguns with Bulwarks against a mixed fleet that has no Bulwark.

### Crossfire results

The opponents and five simple plans play each other. Each number is the win rate against the 7 other plans.

<!-- generated: crossfire plans -->
Measured on 2026-12-24. 6 matches per pair of plans.

| Plan | Win rate |
|---|---|
| Aggressor | 81% |
| Adapter | 74% |
| Even mix of the three ships, never adapts | 74% |
| Defender | 69% |
| Only Torpedo ships | 40% |
| Only Railguns | 33% |
| Only Bulwarks | 29% |
| Upgrades first (passive ones, before its 5th ship) | 0% |

- **Typical match:** 8 waves. 0% reach the longest match. Between plans that mix ship types: 13 waves.
- **The side ahead after 5 waves** wins 86% of the time.
<!-- end -->

- **Fill the fleet first.** A plan that buys upgrades before its 5th ship never wins: ships bring both strength and income. The real choice between ships and upgrades only starts with a full fleet.
- **A single ship type does not work well.**
- **Among the four main plans only,** the even mix wins 78% of its matches, the Aggressor 56%, the Adapter 39% and the Defender 28% (18 matches each). A balanced fleet that never adapts is still a very good plan.
- **An early lead does not decide a match between good plans.** The figure above includes very unequal ones. Between the four main plans (36 matches), the side ahead after 5 waves wins 58% of the time.

### What upgrades and Sentries are worth

One wave between two full fleets of the same ships: 4 Railguns, 3 Torpedo ships and 3 Bulwarks. Only one side has the upgrade.

<!-- generated: crossfire upgrades -->
Measured on 2026-12-24. 80 waves per row.

| Your side has | Win rate | Ships lost | Ships destroyed | Damage to your base | Damage to the enemy base |
|---|---|---|---|---|---|
| Nothing | 44% | 7.8 | 7.4 | 21 | 17 |
| 2 Sentries | 72% | 7.8 | 9.0 | 9 | 17 |
| 1 Sentry | 59% | 7.8 | 8.3 | 14 | 17 |
| 2 Shield waves | 84% | 6.3 | 8.3 | 13 | 40 |
| 2 Big torpedoes | 98% | 5.0 | 9.3 | 5 | 50 |
| 2 Piercing beams | 89% | 5.9 | 8.8 | 9 | 40 |
| The three passives | 94% | 5.7 | 9.1 | 6 | 45 |
| Escort shield | 64% | 7.0 | 7.7 | 17 | 28 |
| Heavy warheads | 61% | 7.3 | 8.1 | 15 | 24 |
| Long barrels | 68% | 6.9 | 8.1 | 12 | 27 |
<!-- end -->

- "Nothing" is not exactly 50%, because the two sides have different formations. Compare the other rows with it.
- **The three passive upgrades are close to each other.** With a range of 800, Long barrels alone won 99%.
- **Active upgrades are very strong for their price,** above all Big torpedoes. Their price then rose from 50 to 75, so two of them take almost the whole income of a full fleet.
- **Sentries protect the base** but do not help the fleet attack. One loses about half its HP in a full wave.

### Shorter skirmishes: income and active weapons

A test of proposed rules, **not in the game yet**: a base of 250 HP, a fleet limit of 2, 3, 4, 6, 8, then 10 ships, 300 starting scrap, and an income that rises with each wave and does not depend on ships. Only the player's side has active weapons, at most 2 per wave. Nobody has passive upgrades. Measured on 2026-12-25 with `Simulations/run_skirmish.gd`: 54 to 72 matches per row, so differences under about 10 points mean nothing.

**Income,** with active weapons at 100 bought only with scrap that no ship needs:

| Income after the first fight, then more each wave | Ships in waves 1 to 7 | Active weapons in waves 1 to 6, in total | Waves | Waves with 10 ships | Win rate |
|---|---|---|---|---|---|
| 100 +20, no active weapons | 2, 3, 4, 6, 8, 10, 10 | 0 | 10 | 5 | 52% |
| 100 +20 | 2, 3, 4, 6, 8, 10, 10 | 0 | 9 | 4 | 87% |
| 120 +20 | 2, 3, 4, 6, 8, 10, 10 | 1 | 9 | 4 | 84% |
| 140 +20 | 2, 3, 4, 6, 8, 10, 10 | 1.8 | 9 | 4 | 93% |
| **160 +10** | 2, 3, 4, 6, 8, 10, 10 | 1.8 | 9.5 | 4.5 | 79% |
| 180, fixed | 2, 3, 4, 6, 8, 10, 10 | 1.8 | 10 | 5 | 76% |

- **A fight lasts about 19 s,** so a match has about 3 minutes of fighting. With 200 base HP it lasts 8 waves, 3 of them with 10 ships.
- **100 +20 pays for the ships and nothing else** until the 7th wave: any earlier active weapon delays a ship.

**Price,** with an income of 160 +10:

| Price | Per wave, waves 1 to 3 | Per wave, waves 4 to 6 | Per wave, from wave 7 | Scrap left at the end | Win rate |
|---|---|---|---|---|---|
| 50 | 1.3 | 0.0 | 2.0 | 505 | 96% |
| 75 | 0.7 | 0.0 | 2.0 | 335 | 92% |
| 100 | 0.6 | 0.0 | 2.0 | 135 | 81% |
| 125 | 0.3 | 0.0 | 1.9 | 100 | 88% |
| 150 | 0.3 | 0.0 | 1.6 | 50 | 95% |
| 200 | 0.3 | 0.0 | 1.1 | 100 | 77% |
| Beam 100, torpedo 150, shield 75 | 0.6 | 0.0 | 2.0 | 130 | 94% |
| The same, buying only torpedoes | 0.3 | 0.0 | 1.6 | 50 | 94% |
| Beam 75, torpedo 100, shield 50, and double for the second in a wave | 1.0 | 0.0 | 2.0 | 125 | 93% |
| The same, buying only torpedoes | 0.5 | 0.0 | 1.6 | 95 | 100% |

- **Waves 4 to 6 have almost no active weapons at any price,** because two new ships take the whole income.
- **With a full fleet, the limit of 2 per wave matters more than the price,** up to about 125.

**One wave between equal fleets,** 100 waves per number (64 to 70 for a weapon with 2 ships). Each number is the change in base damage dealt minus damage taken:

| Ships on each side | One ship less | Piercing beam | Big torpedo | Shield wave |
|---|---|---|---|---|
| 2 | -25 | +7 | +4 | +3 |
| 3 | -21 | +7 | +8 | +6 |
| 4 | -25 | +7 | +15 | +7 |
| 6 | -24 | +11 | +25 | +7 |
| 8 | -28 | +14 | +24 | +10 |
| 10 | -29 | +15 | +25 | +13 |

- **A ship is worth more than an active weapon in small fleets,** and it comes back every wave. Buying one weapon before the ships in every wave wins 0% of matches at 100 scrap, and 68% at 50.
- **From 6 ships, a Big torpedo is worth about one ship** and about twice the other two weapons, so it should cost more.

**Limits of this test:** the simulated player never saves for a campaign, places ships like the scripted opponents and fires as soon as two ships are in reach. The opponents have little to spend their late scrap on, which raises the player's win rate.

### Large fleets

**With 8 ships per side,** the balance holds:

<!-- generated: crossfire fleets -->
Measured on 2026-12-24. The 15 fleets win 40% to 59% of their battles. Railguns beat Torpedo ships 100% of the time, Torpedo ships beat Bulwarks 100% of the time, Bulwarks beat Railguns 100% of the time.
<!-- end -->

### Base damage

How the damage to a base was chosen. Tested before there were upgrades, with a wave every 25 s and a limit of 15 minutes. 3 matches per pair of plans, so differences of a few points mean nothing. Length and early lead only count matches between mixed fleets; matches against single-type fleets are shorter.

| Damage of a ship that reaches the base | Typical match | Waves | Side ahead after 5 waves wins | Even mix | Income first | Only Bulwarks |
|---|---|---|---|---|---|---|
| 10 x share of HP left (the former rule) | 9.5 min | 23 | 64% | 86% | 62% | 14% |
| 15, half of it guaranteed | 5.3 min | 13 | 66% | 86% | 57% | 14% |
| 20 x share of HP left | 4.9 min | 12 | 76% | 93% | 43% | 14% |
| 20, half of it guaranteed | 4.0 min | 10 | 78% | 95% | 29% | 24% |
| **12% of (full HP + explosives) x share of HP left** (chosen) | 6.1 min | 15 | 70% | 88% | 50% | 14% |
| 10% of (full HP + explosives) x share of HP left | 7.4 min | 18 | 62% | 86% | 62% | 14% |
| (HP left + weapon damage) x 0.125 | 4.5 min | 11 | 76% | 90% | 29% | 33% |

- **The two rules with explosives give the match length we want,** and Bulwarks alone do not become a good plan. 12% makes hits hurt more; 10% is the fallback if matches feel decided too early.
- **A guaranteed half was rejected:** an almost destroyed ship should not hurt the base much.
- **The strongest rules decide matches too early,** and investing in the base stops working.
- **Adding HP and weapon damage as they are favors Bulwarks:** they hit almost twice as hard as the others.

### Income per ship

An early test of [different incomes per ship type](CROSSFIRE.md#different-income-per-ship-type-idea), before upgrades existed. Full matches without base upgrades, with a basic income of 50 per wave. The simulation was run outside this project, so its script is not here.

| Income per ship at each launch | Result |
|---|---|
| The same for every ship (5, 10 or 15) | Fleets are full at wave 7 instead of 9. Little else changes. |
| Railgun 5, Torpedo ship 10, Bulwark 15 | The most even result, by a small margin: the best fleet wins 62% instead of 69%. |

- The balance between the three ships holds.
- Matches between mixed fleets still last about 7 minutes.
- Once fleets are full, more than 2,000 scrap piles up.

### Reference fights

These fights are automated tests in `Tests/reference_fights.gd`. Each is tested at battle pace 0.75, 1 and 1.25, along with the example solutions of the [enemy fleets](COMBAT.md#enemy-fleets).

Ships are written as column and row of a **former grid**: `B31` is a Bulwark in column 3, row 1. The 5 columns are centered at 75, 225, 375, 525 and 675 units from the left, and rows are 110 units apart. Row 1 is on the front line.

HP is listed in the order of the ships, and rounded; 0 means destroyed.

<!-- generated: reference fights -->
| Player | Enemy | HP left: player / enemy |
|---|---|---|
| R31 | T31 | 80 / 0 |
| T31 | B31 | 45 / 0 |
| T31 | B41 | 45 / 0 |
| B31 | R41 | 100 / 0 |
| B31 | R31 | 63 / 50 |
| B31 | B41 | 70 / 70 |
| B31 | B31 | 135 / 135 |
| R31 | R31 | 0 / 0 |
| B31 T32 | R21 R41 | 95, 0 / 0, 0 |
| T21 T31 | R21 R41 | 0, 0 / 80, 80 |
| T21 T31 | R31 | 45, 0 / 0 |
<!-- end -->

Four more tests check that the shot that breaks a shield does not touch HP, that a Torpedo ship destroys a Bulwark before its volley, that one volley hits both sides, and that it only misses a Railgun exactly straight ahead.

### What a win matrix can and cannot say

The fleet matrix in `Simulations/analysis.ipynb` is a good way to find broken numbers. Players of Mechabellum made a similar one, unit against unit, and the discussion around it shows how such a table can mislead. The same limits apply here.

| Limit | What it means for us |
|---|---|
| **It looks at one matchup at a time.** A unit that beats many others alone is not always the best in a real army. | Our matrix compares whole fleets, so it already includes some teamwork. A real run or match still asks for more: one fleet must face several different enemies. |
| **Beating a counter is not the same as being strong.** | A single-type fleet crushes the fleet it counters, but wins less than half of its battles on average. Read whole rows, not single cells. |
| **It ignores speed.** Winning slowly can be much worse than winning fast. | Ships cross once, so time matters even more. Also report how long the winner needs. |
| **It mixes killing and holding.** Some ships are useful because they absorb shots, not because they destroy enemies. | Report damage dealt and damage taken for each ship type, separately. |
| **It needs equal costs.** Their table matches armies of similar cost. | Every ship counts as one for now. Once ships have prices, compare fleets of equal price, not equal size. |
| **Placement can reverse a result.** | Each of our cells is an average over 100 formations. A cell near 50% can mean an even fight, or one decided by placement. |
| **The average treats every enemy as equally common.** | In the game, some fleets will appear more often. Once that is known, give them more weight. |

A good or bad cell is a reason to look closer, not a reason to change a stat.

## Next

All on hold while Crossfire is the focus. In a base battle or a run, ships and HP lost matter more than a simple win rate.

### How hard is each enemy fleet?

1. **Measure it.** Run the simulation with `-- --fleets` and show the results in the notebook. For each fleet: the share of formations that win, the share that win losing at most one ship, and which ships win most often.
2. **Play all eight fleets.** Up to five tries each. Fill in the table below.
3. **Tune the enemy formations,** not the ships. Compare steps 1 and 2, change one fleet at a time, then measure again.
4. **Check for fragile wins.** Take formations that win, move one ship by one step (25 units) in each direction, and see how often the win is lost. If it happens often, results will feel random to the player.

Do not change the stats of the three ships during these steps, unless a playtest shows a clear problem.

Targets, proposed and not confirmed:

- 15 to 25% of likely formations beat a normal fleet. Easier fleets can come first, harder ones later.
- Every fleet can also be beaten while losing at most one ship, because losses will carry over between fights.
- Every fleet can be beaten by at least three different ship combinations.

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

### Large battles

With 8 ships per side, the [balance holds](#large-fleets). Still to check, with up to about 10 ships per side:

- whether battles stay readable, and whether placing 10 ships is fun or a chore
- whether single battles need new, larger enemy fleets

## Later and ideas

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

### Comparing branches

For each [branch](COMBAT.md#branches), all at the same level:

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
