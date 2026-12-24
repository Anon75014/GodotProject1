# Game design

Long-term vision. **This is not the build list.** For what to build now, see `PROTOTYPE.md`.

Status labels:
- **[Decided]** agreed by the designer
- **[Decided in principle]** the direction is agreed, the details are not
- **[Proposed]** suggested, not confirmed; ask before building on it
- **[Idea]** raised by the designer, still open

## Pitch

A single-player space opera roguelite autobattler made in Godot. You arrange a small fleet before each battle, then the two fleets fly at each other, clash and cross. Damage, experience and escaped enemies carry through the run.

Main influences: Mechabellum (placement, counters), Slay the Spire (run structure), FTL (lasting damage).

What makes it different: **fleets cross**, so passing beside an enemy matters as much as facing it, and **enemies that escape come back**.

## Two directions

Two ways to turn the combat into a full game are being explored. [Decided] They share the ships, the combat rules, free placement and fleets that cross without stopping. The base battle is tested first, because its first version is small.

| | Roguelite run | Base battle: Crossfire (working name) |
|---|---|---|
| One game | A series of separate fights | One match, with a new wave at a fixed interval |
| Your fleet | Damage and losses carry over | The whole fleet launches again with each wave |
| Between fights | Repair, recruit or upgrade, then choose the next fight | Buy ships while the battle runs |
| Ships that cross | Escape, and may return later | Damage the enemy base |
| You lose when | You have no ships left | Your base reaches 0 HP |
| Main fun | Surviving with what is left | Growing an army and countering the enemy |
| Main risk | Wear feels like a punishment | Matches feel passive or one-sided |

They could merge later: a run where each fight is a short base battle, with an upgrade between them. [Proposed]

Below, **Run structure** and **Persistence** are about the roguelite run only. **Crossfire** has its own section. Everything else is shared.

## Principles

- Mobile is the target platform, for short sessions such as train rides. [Decided]
- Portrait, touch only, playable offline, and a run can be stopped and resumed at any time. [Proposed]
- PvE only. The player should be favored in most fights; the question is how cleanly they win. [Decided]
- Placement decides most of a fight. Active weapons swing the close ones. [Proposed]
- Fights should feel punchy: fast ships, short reloads, and shots from the first seconds. [Decided]
- Large battles need room, so the fleets keep a wide starting gap. [Decided]
- Each ship's behavior fits in one sentence. [Proposed]
- No randomness inside combat (no misses, no crits). Randomness belongs in the map, rewards and enemy fleets. [Proposed]
- The enemy formation is visible before placement. [Proposed]
- Counters come from visible physical rules, not a damage type vs armor type table. [Proposed]
- A ship's value depends on its allies, its position and its enemies. No ship should be the best answer everywhere, and a counter should be a good idea, not an automatic win. [Proposed]

## Combat

- The player's fleet flies up the screen, the enemy's flies down. Combat is automatic. [Decided]
- All ships fly straight at the same constant speed, so the formation the player places is the one that reaches the enemy. [Decided]
- Circling and chasing were considered and dropped for now. [Decided]
- Each ship type fires first at the type it counters, when one is in range. [Decided] This keeps a Bulwark in front from absorbing every Railgun shot.
- A shield absorbs damage before HP, and the hit that breaks it does nothing more. [Decided] Railguns break shields but are weak against armor. Torpedoes ignore armor but are weak against shields. [Decided]
- Ships never collide. When they overlap, one passes above the other. This is visual only. [Decided]
- Combat ends when every ship is destroyed or has left the field. [Proposed]
- Each weapon covers its own shape, so where a ship can fire depends on the ship. [Decided] Shapes: cone, circle in front, line, side arcs.
- Only the Railgun can fire behind it, with a weak gun. Frontal armor does not help once two ships are level or have passed each other. [Proposed]
- Front, side and rear armor can differ. [Proposed]
- Torpedoes have a medium range and explode. [Decided] The explosion also damages nearby enemies, which punishes tight groups. [Proposed]
- Torpedo and Flak explosions never hurt allies. [Proposed]
- Ordinary destroyed ships explode visually only, with no damage. This avoids chain reactions that are hard to read. [Proposed]
- Damage appears as small numbers above the ship that was hit. [To test]
- HP is an arc behind the ship, shown once it is damaged. [To test]

A battle has three phases: **approach**, **crossing**, **aftermath**.

## Placement

- No grid: ships are dragged freely onto the player's side, in the style of Mechabellum. [Decided]
- While a ship is being placed, its attack range appears at low opacity. [Decided]
- Ships keep a minimum distance from each other, positions snap to small invisible steps, and enemies the ship will sweep past are highlighted. [Proposed]
- About 10 ships per side at most. [To test in large battles]

## Ship classes

There are three classes, built from the three current ships. [Decided] More variety comes from branches, not from more classes.

Core triangle: snipers beat breakers, breakers beat armored ships, armored ships beat snipers. [Decided]

| Class | Ship | Role | Strong against | Weak spot |
|---|---|---|---|---|
| Sniper | Railgun | Heavy shots from far away, in a wide cone; breaks shields | Breakers | Armor, and enemies close beside it |
| Breaker | Torpedo ship | Fragile hull behind a small shield; torpedoes explode and ignore armor | Armored ships | Shields; cannot fire sideways or behind |
| Armored | Bulwark | Heavy front armor, a weak long-range gun, and a volley on each side that hits what it passes | Snipers | Torpedoes; a ship exactly straight ahead only faces the light gun |

The former Pulsar is now part of the Bulwark, which clears swarms up close. [Decided]

### Branches

When it levels up, each ship specializes in one of three ways: a plain version that is simply stronger, or one of two subclasses that change how it plays. [Decided]

The names and effects below are [Proposed].

| Ship | Veteran (plain) | Elite subclass: a stronger ship | Fleet subclass: helps the others |
|---|---|---|---|
| Bulwark | Stronger Bulwark | **Reaver:** less armor; its side volleys hit harder and reach further | **Guardian:** gives a shield to the ships placed near it |
| Railgun | Stronger Railgun | **Lancer:** one huge shot with a slow reload | **Flak:** weaker shots that explode and hit groups |
| Torpedo ship | Stronger Torpedo ship | **Siege:** one giant torpedo with a big explosion | **Carrier:** launches drones ahead of the fleet |

- Support is a direction the Bulwark can take, not a class of its own. [Decided]
- Stasis, which slows enemies, is an upgrade for a support ship and not a ship. [Decided] It would belong to the Guardian, along with repairing nearby allies. [Proposed]
- Drones fly straight ahead, absorb shots and explode on contact. Enemies can shoot them down. Flak clears them, and they waste a Lancer's shot. [Proposed]

**Rules for every branch** [Proposed]

- A branch keeps its class's weak spot and its priority target.
- Veteran is reliable in every fight. The two subclasses are better in the right formation and worse in the wrong one.
- Each subclass changes where the player wants to place the ship.

**What the current combat rules mean for these branches.** These points need an answer before building them. The fixes are [Proposed].

| Branch | Problem | Possible fix |
|---|---|---|
| Lancer | The hit that breaks a shield does nothing more, so a Torpedo ship's small shield would absorb the whole huge shot. The Lancer could then lose to the ship it should beat. | Its leftover damage passes through a broken shield |
| Siege | A Torpedo ship needs two torpedoes to destroy a Bulwark, and one giant torpedo leaves no second chance. | One hit must be enough to destroy a base Bulwark (150 HP) |
| Carrier | Railguns fire at Torpedo ships first, even past closer targets, so they would ignore the drones. | Drones count as Torpedo ships when enemies choose a target |
| Guardian | Any shield fully absorbs the hit that breaks it, so even a tiny one cancels a whole Railgun shot or torpedo. | Limit how many ships it protects, not only the size of the shield |
| Guardian | Torpedo ships already have a shield. | Decide whether the two add up |
| Reaver | Longer side volleys leave Railguns fewer safe places. | It must still miss a ship exactly straight ahead |

### Set aside

- **Missile ship** (salvo over the front line) and **assassin** (targets the ship furthest back): possible later branches or upgrades.
- **Stinger** (strong rear fire), **Minelayer** (leaves mines) and **Raider** (earns extra scrap by reaching the far edge): a later addition that trades fighting strength for resources and fewer escapees. [Decided in principle] Whether they become ships, branches or upgrades is open. The Stinger must stay clearly better at rear fire than the Railgun's small rear gun.
- Ramming ships and stealing enemy ships were rejected. [Decided] The kamikaze order replaces ramming (see Kamikaze).

## Active weapons

The player picks a weapon, then a ship, then aims (for example a laser in a straight line) and clicks to fire. [Decided in principle]

Proposed details: time slows while aiming, each weapon belongs to a ship and is lost with it, and weapons share one energy pool.

### Kamikaze

Before a fight, the crew evacuates a ship and leaves it on autopilot, ready to blow up.

- The player turns it on per ship before the fight. That ship's weapons are off for the whole fight. [Decided]
- The player detonates it with a button press during the fight. [Decided]
- Because the crew escapes, the sacrificed ship passes on part of its XP. [Decided] Half of it goes to one ship the player chooses. [Proposed]
- The blast hurts every ship in range, allies included. [Proposed]
- If the ship is destroyed before the button is pressed, there is no blast. [Proposed]
- If the button is never pressed and the ship crosses the field, it survives and its crew returns. [Proposed]
- The blast radius is visible during setup and battle, and the blast looks clearly different from an ordinary explosion. [Proposed]
- The blast grows with the ship's level. [Proposed]
- Each kamikaze ship has one large button at the bottom of the screen. [Proposed]
- The game warns the player before they blow up their last ship, since that ends the run. [Proposed]
- It could be the first active weapon to build, because it needs no aiming. In simulations, it detonates when the most enemies are in range. [Proposed]

## Base battle: Crossfire

Inspired by Direct Strike. The player builds an army that fights on its own, wave after wave.

- The player's army is kept and launched again with every wave. [Decided]
- Ships never stop: they cross, as in the rest of the game. This way, advantages do not pile up as they do in Direct Strike. [Decided]
- Survivors of a wave can meet the next enemy wave. [Decided]
- Ships that get through damage the enemy base. A base at 0 HP loses. [Decided]
- A ship hits the base once, then is gone. If ships stayed there and kept firing, advantages would pile up again. [Proposed]
- Base damage is a fixed value per ship, multiplied by the share of HP it has left. [Proposed]
- Changes to the army apply from the next wave. A pause button is always available. [Proposed]
- Both sides earn scrap over time and buy ships while the battle runs. Income grows, so that matches end. [Proposed]
- One match lasts 5 to 8 minutes. [Proposed] The first test aims for 3 to 4, with 150 HP per base.
- In the first test there is no scrap. The player can change one ship per wave, and the enemy one ship every two waves, announced one wave ahead. [To test]

**The time between waves decides what kind of game it is.** A ship needs 15 to 18 s to reach the enemy base.

| Time between waves | What happens |
|---|---|
| 20 s | Waves never meet. Each wave is a separate fight, and with the same two fleets it always gives the same result. |
| 10 s | Survivors meet the next wave, already damaged. Much less damage reaches the bases, and often none. |

In a throwaway simulation at 10 s, base damage per wave stopped growing after about five waves. This supports the idea that advantages do not pile up. But at 10 s they often disappear completely, so the first version uses 20 s, with 10 s as a setting. Details are in `PROTOTYPE.md`. [To test]

**What to watch**

- Tension must come from the two base HP bars and from adapting to the enemy, since there is no front line.
- Some equal fleets destroy each other completely, so neither base is ever hit.
- If the army never changes, there is nothing to do. The player needs a decision at almost every wave.

**Open questions**

- What does the player see of the enemy's next wave? In the first test: all of it.
- Do ships gain levels and branches here, or are branches bought?
- Is the kamikaze useful here, when ships come back with every wave?

## Run structure

This section and Persistence are about the roguelite run.

- A run ends only when every ship is lost, including the reserve. Losing one battle does not end it. There is no flagship. [Decided]
- Even a single damaged ship can still win a run if it is managed well. [Decided]
- The choice between fights is still open. A branching map exists in the Godot project, but the game should not be a copy of Slay the Spire, and a complex map may not be a good direction. [Decided in principle]
- Ideas raised for it: optional paths that give XP or bonuses but cost damage, and going back to a shop. [Idea]
- Start without a map: after each fight, pick one bonus, then choose between a normal fight and a harder one with a better reward. [Proposed] The first test is in `PROTOTYPE.md`.
- After each fight, pick one of three rewards or take scrap instead. [Proposed]
- Nodes: fight, elite, shipyard (repair or upgrade), shop, event. [Proposed]
- Fights of increasing difficulty come first; unique bosses can come later. [Decided]
- Final fight: the Admiral, a handmade fleet reinforced by ships that escaped earlier. [Proposed]

### Between and before battles

- Recruitment is its own screen between battles. [Decided]
- Before a battle, the inventory lists every ship the player owns, and they drag in the ones they want to use. The rest stay in reserve. [Decided]
- Choosing who fights is a strategy, for example to give certain ships XP. [Decided]
- Reserve ships earn no XP and do not heal for free. [Proposed]

### Fleet styles

- A player can build a small fleet of strong ships or a large fleet of weaker ones. Both must be able to win. [Decided]
- Upgrade offers lean towards the player's fleet size: a small fleet sees more upgrades suited to a few high-quality ships. [Decided in principle]
- Sacrificing a high-level ship that is no longer needed is a valid strategy: a kamikaze passes on part of its XP, which helps a player change fleet style during a run. [Decided in principle]

### What the map shows

These rules apply if the run has a map. With a simple choice of fights, the same idea holds: a general picture, not every detail.

- The map gives a general idea of the fleets on each path, without full detail, so the player can plan a build towards the boss. [Decided]
- Some surprises and blind choices remain, so that experienced players do not get bored. [Decided]
- Paid scouting: spend scrap to learn more about a node or path. For later, aimed at experienced players. [Decided in principle]

The closer the fight, the more the player sees [Proposed]:

| When | What the player sees |
|---|---|
| Start of the run | The boss and its main class |
| Whole map | For each fight, an icon for the main class and a threat level from 1 to 3 |
| Next fights within reach | Number of ships, and which classes |
| Before placement | The full formation and its subclasses |

- Icons are true but incomplete: "Snipers" means mostly snipers, with other ships mixed in. [Proposed]
- Some nodes show only "?" and give better rewards. [Proposed]
- The boss and the richest path often call for different builds. [Proposed]
- Higher difficulties hide more. [Proposed]

### Escaped enemies

- Surviving enemies join later fleets on the map, and can spread over several of them. [Decided]
- Sacrificing one ship to avoid a fight is allowed. Its price is facing almost the whole enemy fleet again later. [Decided]
- The player sees which fights they joined. [Proposed]

**Main risk:** good players snowball, while beginners quickly face very hard fights. Ways to limit it, all [Proposed]:

- After a real fight, at most two escapees are added to any later fight. The others wait for later ones, so enemies are never erased for free.
- A fleet skipped with a sacrifice stays together and comes back as one fight.
- They keep their damage and pay a bounty when destroyed. The bounty is worth less than a clean win, so that letting enemies escape on purpose is never the best plan.
- Because they are visible, the player can choose a path that avoids them.
- Escapees from the first fights only return much later.
- Strong players find their challenge in optional harder nodes with better rewards.

## Persistence

### Levels and branches

- Ships gain XP and level up, raising HP and damage. [Decided]
- XP is shared equally by every ship that fought and survived, plus a small role bonus. [Proposed]
- The XP of a fight depends on how strong the destroyed enemies were. Escaped enemies give nothing until they are destroyed. [Proposed]
- Branches unlock by leveling up. [Decided] At level 2, the player makes one free, permanent choice between the three. Later levels improve that branch. [Proposed]
- Level 2 comes early, after about two fights for a ship that fights often. [Proposed]
- Shops can offer free level-ups, for example to turn a level 1 ship into the drone ship needed for the next fight. [Idea] To keep XP useful: one per shop, for some scrap. [Proposed]
- Recruitment sometimes offers a ship that already has its branch, for more scrap, so that large fleets can buy specialists. [Proposed]
- Maximum level 3. [Proposed, but probably too low for a small elite fleet]

### Losses, repairs and scrap

- A destroyed ship can be rebuilt for less than a new one, but returns to level 1. [Decided]
- It also loses its branch, and chooses again at level 2. [Proposed]
- Passive or active upgrades are bought for individual ships as they level. [Decided] Rebuilt ships keep them. [Proposed]
- Hull damage carries over between fights. [Proposed]
- Scrap is the single currency for repairs, ships and upgrades. [Proposed]

## Open questions

- Which direction is more fun: the roguelite run, the base battle, or both together?
- How many ships fight at once (about 10?), and how many can wait in reserve?
- How does a lone ship survive the ship type that counters it?
- How many active weapons per fight, and how strong?
- What unlocks between runs?
- Do the escapee limits stop beginners from spiraling, without making escapees harmless?
- What counts as skipping a fight with a sacrifice, and what as a real fight that was lost?
- Is the aftermath phase fun enough to deserve its own ships?
- How strong must the Veteran be to compete with the two subclasses?
