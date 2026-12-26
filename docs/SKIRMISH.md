# Skirmish

A short base battle: one match of a larger [campaign](CAMPAIGN.md). [Decided] It is played alone, as **Skirmish test** in the menu, or from the [campaign map](CAMPAIGN.md#attacking), with the same rules. The player builds an army that fights on its own, wave after wave. Inspired by Direct Strike.

The question to answer: **does the player have an interesting choice at almost every wave?**

Ships and combat rules are in [BATTLE.md](BATTLE.md). Simulation results are in [BALANCE.md](BALANCE.md#skirmish-results).

## Built now

Both sides play by the same rules, except that **only the player has active weapons.** [Decided]

### Waves and bases

Combat rules and ship stats are the same as in Battle test, except for these:

1. Each side has a base, behind its ships: it fills the spawn area. The front lines are further apart than in Battle test. Fights are the same, only a little later.
2. The whole fleet launches at the start, then again with every wave, with full HP and shield.
3. A ship that reaches the enemy base hits it once and leaves the field.
4. Damage to a base depends on the ship: its weight (full HP) and the explosives on board, times its share of HP left. A big ship hits hard by its weight, a Torpedo ship by its warheads, and an almost destroyed ship does almost nothing. Shields do not count.
5. The match ends when a base reaches 0 HP. If both do in the same step, it is a draw. If the match reaches its longest duration, the base with more HP wins.

<!-- generated: match -->
| Rule | Value |
|---|---|
| Base HP | 200 |
| Time between waves | The player decides, once the fight is over |
| Damage to a base | 12% of (full HP + explosives), x share of HP left |
| Longest match | 24 waves |
| Distance between the two front lines | 1400 units (Battle test: 1000) |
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
| Starting scrap | 300 |
| Income, when a fight is over | 160 after the first, then 10 more each time. The same for both sides |
| Any ship | 100 |
| Selling a ship that has fought | 70 |
| Selling a ship bought since the last wave | 100, so that a mistake costs nothing |
| Largest fleet | No limit but scrap and space: ships stand at least 100 units apart |
<!-- end -->

- **The player starts each wave with a button.** Once the fight is over, the game waits, with no time limit.
- Everything can be done at any time, also during a pause. It applies from the next wave.
- Moving a ship is free.
- **The income is the same for both sides, whatever they own.** [Decided] It arrives when the fight is over. When ships earned income, building them was the obvious best choice.
- **A fleet has no largest size.** [Decided] Only scrap, the space in the spawn area and other things to buy limit it. About 21 ships fit in the area. A limit for each wave was tried, and felt annoying.
- The starting scrap, the income, the base HP and the prices of active weapons are numbers to try. [Proposed]
- The end of a match shows the scrap that was not spent, as "Scrap saved for the campaign", or "Unspent scrap" in a campaign. It has no effect yet: it tests whether players feel like saving. [Proposed]
- Destroying ships gives no scrap. The winning side already gains base damage and information.

### Active weapons

Called active upgrades in the code. For one ship, in the next wave only. [Decided] The player drags from the glowing ship to aim, and releases the mouse to fire.

<!-- generated: actives -->
At most 2 per wave.

| Weapon | Ship | Price | Aim | Effect |
|---|---|---|---|---|
| Piercing beam | Railgun | 75 | Line: 900 long, 80 wide, up to 60 degrees from straight ahead | 60 damage to every enemy on it |
| Big torpedo | Torpedo ship | 100 | Circle: radius 150, up to 500 units away | Explodes after 1 s: 80 damage to every enemy inside |
| Shield wave | Bulwark | 50 | Cone: 300 long, 45 degrees either side, any direction | Gives a 40 shield to every ally inside, Sentries included |
<!-- end -->

- The second one in a wave costs the same as the first. [Decided]
- Time slows to 20% while aiming, for 3 real seconds at most. After that, the player can still aim, at normal speed.
- After the player fires, time stays slow until the damage is done, then speeds up again smoothly: about 2 s for a Piercing beam and 3 s for a Big torpedo. The rules do not change, only the speed on screen.
- A right click, Escape, or releasing close to the ship cancels the aim. The weapon is kept.
- It is lost if the ship is destroyed or leaves the field first. Cancelling it before the launch gives the full price back.
- Frontal armor counts against a Piercing beam, not against a Big torpedo.
- While aiming a Big torpedo, white circles show where the enemies will be when it explodes.

### Turret: the Sentry

Defense only: it never attacks the base, and stays until destroyed. [Decided]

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

Scripted, in `Scenes/Battle/skirmish_ai.gd`. They follow the same rules and the same fog as the player. They have no active weapons and buy no passive upgrades. [Decided] They shop as soon as a fight is over, before the player makes any change, and again if they scout. Each one is a small set of numbers, so that a program can tune them later.

| Opponent | Style |
|---|---|
| Easy | A few ships, mostly of one type, close together in one area. It ignores the player, changes slowly and never moves a ship |
| Normal | An even mix that leans towards counters of what it saw. After each fight, it moves up to two ships towards ships they counter |
| Aggressor | Many Railguns and Bulwarks, leaning towards counters of what it saw. No Sentry |
| Defender | The same ships as the Aggressor. Once it has 10 ships, it buys two Sentries |
| Adapter | Counters what it saw the most, and sells ships that no longer work. One Sentry once it has 10 ships |

**Easy** [Details proposed] picks its main ship type and its area at random: left, middle or right. Three ships out of four are of the main type. It never has more than 6 ships, although the rules allow more, and picks another main type every 4 waves. Once it has its 6 ships, it replaces at most one every 2 waves, in the same place.

**Normal** [Proposed] only moves a ship that faces no known enemy of the type it counters, or whose target is already faced by an ally while another has nobody. The ship goes to the target that the fewest of its allies face: straight in front of it, or just beside it for a Bulwark, which fires sideways. It knows the last wave, or the next one if it has scouted. When every ship is well placed, nothing moves.

Aggressor, Defender and Adapter never move ships, and place new ones without looking at where the player's ships are.

### Screen

| | Left | Middle | Right |
|---|---|---|---|
| **Top** | The player's base, where ships spawn | Combat area, with a zone for turrets at each end. The enemy's is in the fog | Enemy base, hidden by fog |
| **Bottom** | Fleet layout | Shop | Menu: opponent, Start or Pause, Main menu |

- The **fleet layout** is where the next wave is prepared. The **spawn area** shows the same wave at full size, but only between fights: it appears once the last explosions and damage numbers are gone. During a fight, use the layout. Beside the layout, a second small layout shows what is known of the enemy: its last wave, or its next one after scouting.
- **Click a ship of the shop to buy it.** It goes to the middle of the spawn area, or to the closest free place: in front, then behind, then in the rows above and below. It can also be dragged from the shop.
- Drag a ship to move it, in the layout or, between fights, in the spawn area: the result is the same. Drag it onto the shop to sell it.
- The ship that was just bought, moved or clicked shows its range. The next click anywhere hides it.
- Each match picks a random background and, in Skirmish test, a random station for each side (`BASE_PICTURES` in `skirmish.gd`). This is only for looks. Most stations are not in Git, because their licence forbids sharing the files. Copy them by hand into `Assets/Bases`; without them, both sides use `Base_1.png`.
- The shop has three tabs: **Ships**, **Active** and **Defense**. Sentries are in Defense.
- With the Active tab open, click a ship of the next wave to load its active weapon, and again to cancel it. The card can also be dragged onto the ship.
- Sentries are bought between fights only. Click one in the shop to put it in the middle of its zone, or drag it from the shop. It can then be moved, or dragged back to the shop to cancel it.
- The large button and Space start the next wave, and pause during a fight.
- Both sides of the battlefield have the same size. The HP of each base is at the top of its area, as a number and a bar.
- "Play again" restores the starting purchases. "Surprise me" picks an opponent at random and names it at the end.
- **In a campaign,** the map chooses the opponent and the two stations. "Back to the map" and "Give up" replace "Main menu" and "Play again".

### Why it works this way

- The player's army is kept and launched again with every wave. [Decided]
- Ships never stop: they cross, as in the rest of the game. This way, advantages do not pile up as they do in Direct Strike. [Decided]
- Ships that get through damage the enemy base. A base at 0 HP loses. [Decided]
- A ship hits the base once, then is gone. If ships stayed there and kept firing, advantages would pile up again. [Proposed]
- Both sides earn the same scrap after every fight. There are no base upgrades. [Decided]
- The greedy or aggressive choice belongs in the campaign, not in skirmishes. [Decided]
- Ships can be sold for part of their price. [Decided]
- Fleets are bigger than in Battle test. [Decided in principle]
- The enemy's next wave is hidden. Ships that get through reveal it. [Decided]
- The enemy base is hidden unless a player ship is close. [Decided]
- The fleet is prepared in its own area, separate from the combat area. [Decided]
- The opponent is scripted at first, with the same information as the player. [Decided in principle]
- The player decides when the next wave starts, which suits a game against the computer. A timer would be needed against other players. [To test]
- One match lasts about 7 waves. [To test]

**Waves never meet:** each one is a separate fight, and with the same two fleets it always gives the same result. When a wave launched every 10 s, survivors met the next one, already damaged, and more than half of the pairs of different fleets never damaged a base. Simulations use a wave every 25 s, which gives exactly the same matches.

### In the code

| File | What it does |
|---|---|
| `Scenes/Battle/skirmish_match.gd` | Waves, bases, prices, turrets and scouting, with no graphics |
| `Scenes/Battle/combat_sim.gd` | What active weapons hit, along with the rest of combat |
| `Custom_Ressources/PrototypeShipData.gd` | The numbers of the active weapons, the passive upgrades and the Sentry |
| `Scenes/Battle/skirmish_ai.gd` | The opponents. They use the same functions as the player and see no more |
| `Scenes/Maps/skirmish.gd` | The screen, for Skirmish test and for the campaign |
| `Scenes/Battle/battle_view.gd` | Ships and shots on screen, shared with Battle test |

## Next

In this order:

1. **Playtest** skirmishes without a fleet limit. The table and the questions are in [STATUS.md](../STATUS.md#skirmish-playtest).
2. **Skirmish test becomes the first skirmish of the game,** with a hard limit of 8 ships. [Decided]
3. **Trained opponent,** once the rules stop changing. It must beat the scripted ones. [Decided in principle]

## Later and ideas

### What to watch

- Tension must come from the two base HP bars and from adapting to the enemy, since there is no front line.
- Some equal fleets destroy each other completely, so neither base is ever hit.
- If the army never changes, there is nothing to do.

### After this playtest

- **New active weapons.** [Decided in principle]
- **Bulwark push:** moves enemies sideways. The designer likes it, for later. [Idea]
- **One-time scan** of the enemy's planned fleet. The designer likes it, for later. [Idea]
- **Hard AI:** rearranges its whole fleet based on the player's last wave. [Proposed]
- **A larger map as fleets grow,** with ships that look smaller. To try in Battle test first. [Idea]

### More to buy in the shop

**Rule for every addition** [Proposed]: it should change where the player wants to place ships. In playtests, placement is what makes the game stand out, even with large fleets: what matters is which ship faces which.

Avoid upgrades that remove a ship's weakness or simply cover more of the field.

Suggested order, now that active weapons and a turret exist [Proposed]:

1. **One or two new ships with different prices.**
2. **A technology tree,** once there is enough content. It could lead to the [branches](BATTLE.md#branches).

### Vision and long-range weapons [Idea]

Future weapons with a very long range could only fire at what their side sees. Sentries would then be useful for attack too: placed forward, they would show targets to the ships behind them.

### Open questions

- Are active weapons and Sentries good enough to be chosen over one more ship?
- Do ships gain levels and branches here, or are branches bought?
- Is the [kamikaze](BATTLE.md#kamikaze) useful here, when ships come back with every wave?
