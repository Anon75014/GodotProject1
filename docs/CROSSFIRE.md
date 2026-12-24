# Crossfire

The base battle, and the main game for now. The player builds an army that fights on its own, wave after wave. Inspired by Direct Strike.

The question to answer: **does the player have an interesting choice at almost every wave?**

Ships and combat rules are in [COMBAT.md](COMBAT.md). Simulation results are in [BALANCE.md](BALANCE.md#crossfire-results).

## Built now

Both sides play by exactly the same rules.

### Waves and bases

Combat rules and ship stats are the same as in Combat Test, except for these:

1. Each side has a base, behind its ships: it fills the spawn area. The front lines are further apart than in Combat Test. Fights are the same, only a little later.
2. The whole fleet launches at the start, then again with every wave, with full HP and shield.
3. A ship that reaches the enemy base hits it once and leaves the field.
4. Damage to a base depends on the ship: its weight (full HP) and the explosives on board, times its share of HP left. A big ship hits hard by its weight, a Torpedo ship by its warheads, and an almost destroyed ship does almost nothing. Shields do not count.
5. The match ends when a base reaches 0 HP. If both do in the same step, it is a draw. If the match reaches its longest duration, the base with more HP wins.

<!-- generated: match -->
| Rule | Value |
|---|---|
| Base HP | 400 |
| Time between waves | The player decides, once the fight is over |
| Damage to a base | 12% of (full HP + explosives), x share of HP left |
| Longest match | 24 waves |
| Distance between the two front lines | 1400 units (Combat Test: 1000) |
| Distance from a base to the front line behind it | 100 units |
| Distance from the enemy front line at which a ship scouts | 500 units |
<!-- end -->

<!-- generated: base damage -->
| Ship | Full HP | Explosives | Damage with full HP | With 10% of its HP |
|---|---|---|---|---|
| Railgun | 80 | 45 | 15 | 1.5 |
| Torpedo ship | 45 | 115 | 19 | 1.9 |
| Bulwark | 150 | 0 | 18 | 1.8 |
<!-- end -->

### Scrap and shop

<!-- generated: prices -->
| Rule | Value |
|---|---|
| Starting scrap | 400 |
| Income, when a fight is over | 60, and 10 more for each ship launched |
| Any ship | 100 |
| Selling a ship that has fought | 70 |
| Selling a ship bought since the last wave | 100, so that a mistake costs nothing |
| Largest fleet | 10 ships |
<!-- end -->

- **The player starts each wave with a button.** Once the fight is over, the game waits, with no time limit.
- Everything can be done at any time, also during a pause. It applies from the next wave.
- Moving a ship is free.
- **Ships bring income, everything else does not.** [Decided] A ship pays for each wave it is launched in, even if it is destroyed. The scrap arrives when the fight is over. So the losing side keeps its income, and upgrades and Sentries are power or safety without income.
- Destroying ships gives no scrap. The winning side already gains base damage and information.

### Passive upgrades

For a whole ship type, from the next wave to the end of the match, also for ships bought later. They only have advantages. [Decided]

<!-- generated: passives -->
200 scrap each.

| Upgrade | Ship | Effect |
|---|---|---|
| Long barrels | Railgun | Its main gun reaches 700 units instead of 650 |
| Heavy warheads | Torpedo ship | Its explosions are wider: 160 units instead of 120 |
| Escort shield | Bulwark | Gives a 25 shield to the nearest ship right behind it, at most 150 units away |
<!-- end -->

- **Escort shield:** each Bulwark protects one ship, and no ship is protected twice. The fleet layout links the two with a blue line.
- The passive upgrades of the enemy's last wave are written in the shop.

### Active upgrades

For one ship, in the next wave only. [Decided] The player drags from the glowing ship to aim, and releases the mouse to fire.

<!-- generated: actives -->
75 scrap each, at most 2 per wave.

| Upgrade | Ship | Aim | Effect |
|---|---|---|---|
| Piercing beam | Railgun | Line: 900 long, 80 wide, up to 60 degrees from straight ahead | 60 damage to every enemy on it |
| Big torpedo | Torpedo ship | Circle: radius 150, up to 500 units away | Explodes after 1 s: 80 damage to every enemy inside |
| Shield wave | Bulwark | Cone: 300 long, 45 degrees either side, any direction | Gives a 40 shield to every ally inside, Sentries included |
<!-- end -->

- Time slows to 20% while aiming, for 3 real seconds at most. After that, the player can still aim, at normal speed.
- After the player fires, time stays slow until the damage is done, then speeds up again smoothly: about 2 s for a Piercing beam and 3 s for a Big torpedo. The rules do not change, only the speed on screen.
- A right click, Escape, or releasing close to the ship cancels the aim. The upgrade is kept.
- It is lost if the ship is destroyed or leaves the field first. Cancelling it before the launch gives the full price back.
- Frontal armor counts against a Piercing beam, not against a Big torpedo.
- While aiming a Big torpedo, white circles show where the enemies will be when it explodes. Both sides see where a Big torpedo will land.
- Enemy ships with an active upgrade glow in red.

### Turret: the Sentry

Defense only: it earns nothing, never attacks the base, and stays until destroyed. [Decided]

<!-- generated: turret -->
| Rule | Value |
|---|---|
| Price | 150. At most 2 at a time |
| Place | 200 to 400 units in front of its own front line |
| HP | 350 |
| Weapon | 15 damage every 1 s, up to 250 units all around |
| Paid to the enemy when destroyed | 75 scrap |
| Seen by the enemy | Once a ship or a Sentry is within 800 units |
<!-- end -->

- It appears with the next wave. Until then, it can be moved, or cancelled for its full price. After that, it cannot be moved or sold.
- Damage stays from one wave to the next, and there is no repair.
- Enemies aim at it like at any ship: after their priority target, the nearest first. So it also draws shots away from the fleet.

### Fog of war

- The enemy's next wave is hidden, including the first one.
- Launched ships come out of the fog when one of the player's ships or Sentries is close enough. Each side still always knows the opponent's last wave, shown in the small layout.
- When one of its ships gets close enough to the enemy's front line, a side sees the enemy's next wave, until it launches. This happens 11 to 14 s after a launch. The player then has all the time they want to react.
- The enemy's half of the map is in the fog, and a little more. **The map itself stays visible, but dark like at night:** the background and the enemy base. Ships, Sentries, shots and explosions there are hidden. The player's ships and Sentries clear the fog around them, little by little as they come closer.
- **A Sentry placed forward sees the enemy's Sentries** as soon as it appears. It never reveals the next wave: only ships do.
- The HP of the enemy base is always shown, fainter while the base is in the fog.

### Opponents

Scripted, in `Scenes/Battle/crossfire_ai.gd`. They follow the same rules and the same fog as the player. They shop as soon as a fight is over, before the player makes any change, and again if they scout. Each one is a small set of numbers, so that a program can tune them later.

| Opponent | Style |
|---|---|
| Aggressor | Ships first, then passive upgrades, then two active upgrades per wave. No Sentry |
| Defender | Fills its fleet, then buys two Sentries before anything else. Then passive upgrades and two active upgrades per wave |
| Adapter | Counters what it saw, and sells ships that no longer work. Then passive upgrades, one Sentry and two active upgrades per wave |

They use an active upgrade as soon as it touches two ships, or one if the ship may not get another chance. They ignore enemies too far away for the player to see them.

### Screen

| | Left | Middle | Right |
|---|---|---|---|
| **Top** | The player's base, where ships spawn | Combat area, with a zone for turrets at each end. The enemy's is in the fog | Enemy base, hidden by fog |
| **Bottom** | Fleet layout | Shop | Menu: opponent, Start or Pause, Main menu |

- The **fleet layout** is where the next wave is prepared. It moves to the spawn area when the wave launches. Beside it, a second small layout shows what is known of the enemy: its last wave, or its next one after scouting.
- Drag a ship from the shop to the fleet layout to buy it, inside the layout to move it, and back onto the shop to sell it.
- While a ship is held with the mouse, the spawn area shows where it will start, with its range.
- Each match picks a random background and a random station for each side (`BASE_PICTURES` in `crossfire.gd`). This is only for looks. Most stations are not in Git, because their licence forbids sharing the files. Copy them by hand into `Assets/Bases`; without them, both sides use `Base_1.png`.
- The shop has four tabs: **Ships**, **Passive**, **Active** and **Defense**. Sentries are in Defense.
- With the Active tab open, click a ship of the fleet to load its upgrade, and again to cancel it. The card can also be dragged onto the ship.
- Drag a Sentry from the shop to the combat area. Its zone and its range are shown.
- The large button and Space start the next wave, and pause during a fight.
- Both sides of the battlefield have the same size. The HP of each base is at the top of its area, as a number and a bar.
- "Play again" restores the starting purchases. "Surprise me" picks an opponent at random and names it at the end.

### Why it works this way

- The player's army is kept and launched again with every wave. [Decided]
- Ships never stop: they cross, as in the rest of the game. This way, advantages do not pile up as they do in Direct Strike. [Decided]
- Ships that get through damage the enemy base. A base at 0 HP loses. [Decided]
- A ship hits the base once, then is gone. If ships stayed there and kept firing, advantages would pile up again. [Proposed]
- Both sides earn scrap with every wave, more with a larger fleet, and buy ships while the battle runs. There are no base upgrades. [Decided]
- Ships can be sold for part of their price. [Decided]
- Fleets are bigger than in Combat Test. [Decided in principle]
- The enemy's next wave is hidden. Ships that get through reveal it. [Decided]
- The enemy base is hidden unless a player ship is close. [Decided]
- The fleet is prepared in its own area, separate from the combat area. [Decided]
- The opponent is scripted at first, with the same rules and information as the player. [Decided in principle]
- The player decides when the next wave starts, which suits a game against the computer. A timer would be needed against other players. [To test]
- One match lasts up to about 20 waves. [To test]

**Waves never meet:** each one is a separate fight, and with the same two fleets it always gives the same result. When a wave launched every 10 s, survivors met the next one, already damaged, and more than half of the pairs of different fleets never damaged a base. Simulations use a wave every 25 s, which gives exactly the same matches.

### In the code

| File | What it does |
|---|---|
| `Scenes/Battle/crossfire_match.gd` | Waves, bases, prices, turrets and scouting, with no graphics |
| `Scenes/Battle/combat_sim.gd` | What active upgrades hit, along with the rest of combat |
| `Custom_Ressources/PrototypeShipData.gd` | The numbers of the upgrades and the Sentry |
| `Scenes/Battle/crossfire_ai.gd` | The opponents. They use the same functions as the player and see no more |
| `Scenes/Maps/crossfire.gd` | The screen |
| `Scenes/Battle/battle_view.gd` | Ships and shots on screen, shared with Combat Test |

## Next

In this order:

1. **Playtest** upgrades, the Sentry and the slower waves. The table and the questions are in [STATUS.md](../STATUS.md#crossfire-playtest).
2. **Trained opponent,** once the rules stop changing. It must beat the scripted ones. [Decided in principle]

## Later and ideas

### What to watch

- Tension must come from the two base HP bars and from adapting to the enemy, since there is no front line.
- Some equal fleets destroy each other completely, so neither base is ever hit.
- If the army never changes, there is nothing to do.

### Different income per ship type [Idea]

Stronger ships would earn less, which gives another way to balance them. An [earlier test](BALANCE.md#income-per-ship) found it useful, but the three ships cost the same and are already balanced. Wait for a ship that is cheap, weak and earns more: that is a real choice between greedy and strong.

### More to buy in the shop

**Rule for every addition** [Proposed]: it should change where the player wants to place ships. In playtests, placement is what makes the game stand out, even with full fleets: what matters is which ship faces which.

Avoid upgrades that remove a ship's weakness or simply cover more of the field.

Suggested order, now that upgrades and a turret exist [Proposed]:

1. **One or two new ships with different prices,** for example a cheap, weak one that earns more. Different incomes per ship type become useful here.
2. **A technology tree,** once there is enough content. It could lead to the [branches](COMBAT.md#branches).

Another passive upgrade to try: a ship type changes which type it targets first.

### Vision and long-range weapons [Idea]

Future weapons with a very long range could only fire at what their side sees. Sentries would then be useful for attack too: placed forward, they would show targets to the ships behind them.

### Open questions

- Are upgrades and Sentries enough to use scrap once a fleet is full?
- Do ships gain levels and branches here, or are branches bought?
- Is the [kamikaze](COMBAT.md#kamikaze) useful here, when ships come back with every wave?
