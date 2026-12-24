# Status

Last updated: 24 December 2026. The history is in [LOG.md](LOG.md).

**Now:** playtest the second version of Crossfire. The first impression is good: it is already fun.

## Where each area stands

| Area | State | Next |
|---|---|---|
| [Crossfire](docs/CROSSFIRE.md) | **Main focus.** Playable, with scrap, a shop, 10 ships, fog of war and three scripted opponents | Playtest, then one upgrade per ship |
| [Single battle](docs/COMBAT.md) | Three ships, playable in Combat Test | Nothing before the Crossfire upgrades |
| [Balance](docs/BALANCE.md) | All 15 fleets of 4 ships win 43 to 59% of their battles | On hold: how hard each enemy fleet is |
| [Roguelite run](docs/ROGUELITE.md) | On hold, not built | Simulate runs of five fights |

All automated tests pass: 62 for combat, 19 for Crossfire.

## Crossfire playtest

Play at least one match against each opponent.

| Date | Opponent | Result | Waves | Base upgrades | Did I use scouting? | A choice at every wave? | Another match at once? |
|---|---|---|---|---|---|---|---|
| | Aggressor | | | | | | |
| | Builder | | | | | | |
| | Adapter | | | | | | |

**Watch for**

- An even mix of ships wins 88% of simulated matches. Is it enough to beat every opponent without thinking?
- Once the fleet has 10 ships, is there still something to do?
- Are the ships of the fleet layout big enough?
- Did you have a real choice at almost every wave?
- Was scouting useful, and did you have time to react to it?
- Did you upgrade your base? Did it feel like a risk?
- Could you tell which side was winning, and why?

## Known problems

| Area | Problem |
|---|---|
| Crossfire | The even mix of ships is too good against the scripted opponents |
| Crossfire | Scrap piles up once a fleet has 10 ships |
| Balance | Railguns with Bulwarks are a bit too strong together, at 59%. To watch, not to fix yet |
| Balance | Wins are costly: 36% of them lose 2 or 3 ships, and about 23% of battles are draws. This matters if losses carry over between fights |
| Single battle | Weapons could be easier to read, above all with many ships on screen |
