# Single battle: 22 and 23 December 2026

Archive: how the combat rules were reached. The current rules are in [BATTLE.md](../BATTLE.md), and later changes in [LOG.md](../../LOG.md). Numbers here are those of the time.

## Changes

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

## Playtests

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

## Decisions and rejected ideas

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
