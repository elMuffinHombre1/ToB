# Tower of Babel

Turn-based roguelike built in **Godot 4.7** (GDScript). 3D characters on a flat hex grid, TFT-style board with cinematic attack shots.

## Running it

1. Open `project.godot` in Godot 4.7.
2. Press **F5**. The main scene is `main/BattleTest.tscn`, a test fight on a hex board.
3. The battle log prints to the **Output** panel.

**Your turn** (command menu, bottom right)
- `1` Move: faint **blue** hexes show where you can go; hover one to preview the path, click to walk (once per turn)
- `2` Basic Attack / `3` Special Attack: click a **red** enemy, or `Tab` / arrow keys to cycle and `Enter` to confirm
- `4` Items, `5` End Turn. `Esc` or right-click cancels Move or an attack

**HUD**
- Top left: player name, HP bar (turns red at 30% or below) and AP
- Top right: combat log of the last 10 actions, blue for you, red for enemies

**Camera** (Expedition 33 style, always behind the player, every change an eased glide)
- Default: low over your shoulder, facing the nearest enemy
- Move: the same shot lifts a little higher so the nearby hexes are easy to see
- Picking a target turns to frame it; your attacks push in behind you
- Enemy turns: the camera stays behind you and turns to watch the enemy that is acting
- Hold `Space` to peek at the whole board; mouse wheel zooms and `Q` / `E` rotate that view

## Combat rules

- Turn order by speed (initiative queue); on a tie, non-players go first
- Flat-top hex grid; move range = speed ÷ 2 rounded up
- One move plus one action per turn. The action is an attack (basic or special) or an item, never both
- Attacking ends the turn; after an item you can still move, and the turn ends once you have
- Basic attack: 0 AP, gives +1 AP. Special attack: costs AP. Everyone gains AP each turn (capped)
- Hit chance = action accuracy + attacker accuracy − target evasion (5–95%)
- Defence and magic defence are % reduction (max 75%); crits deal 2×
- Line of sight is set per attack; walls block it, units don't
- Anyone targeted by an action turns to face whoever did it
- Status effects stack potency and tick at the end of the owner's turn
- Win: gold from enemies plus a chance of a potion. Lose: the whole run resets

## Folder layout

| Folder | What's in it |
|---|---|
| `core/` | Turn order, hex grid, camera rig, RNG and run state (autoloads: `RNG`, `RunState`) |
| `combat/` | Actions (`ActionData` + `.tres`), damage maths, post-combat rewards |
| `entities/` | Characters: shared base, player, enemies and enemy AI |
| `dungeon/rooms/` | Encounters (`EncounterData` + `.tres`): board size, walls, spawns, enemies |
| `ui/hud/` | Command menu (`ActionMenu`), player HP panel (`PlayerHud`), combat log (`CombatLog`) |
| `main/` | Test battle scene |
| `items/`, `ui/`, `shared/` | Placeholders for later |

Characters are coloured capsules for now. To use a real model, put it inside the `Visual` node of a character scene and delete the `Body` and `Facing` placeholders: `CharacterAnimator` finds its AnimationPlayer and plays animations named `idle`, `walk`, `attack`, `special`, `use_item`, `hurt`, `dodge`, `die`.

New enemies need no code: make a scene inherited from `entities/common/BaseCharacter.tscn`, give it a stats `.tres` and an actions list, then add it to an encounter.
