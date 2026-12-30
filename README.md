# Godsim: Essence

A compact, asset-free **2D god simulator** prototype for Godot 4.8. It takes inspiration from *Black & White*: villagers act autonomously, their belief fuels divine power, and the player shapes a settlement through miracles rather than direct unit control.

## Run

Open `scenes/main.tscn` and press **F6**, or run the project with **F5**. The main scene is already configured in `project.godot`.

## Controls

| Input | Action |
| --- | --- |
| **WASD / arrow keys** | Pan the camera |
| **Mouse wheel** | Zoom |
| **Left mouse** | Cast the selected miracle at the cursor |
| **Right mouse** | Inspect the nearest villager |
| **1 / 2 / 3** | Select Bless / Rain / Smite |
| **Space** | Pause or resume simulation time |
| **F1** | Show or hide the controls |
| **Esc** | Close the villager inspector |
| **R** | Restart after your civilization falls |

## Prototype game loop

- Villagers independently seek **food**, **water**, **shelter**, **work**, and **worship**.
- Hunger, thirst, energy, health, and individual faith create pressure on the settlement.
- Collective belief increases mana regeneration; worship provides additional mana.
- **Bless** restores villagers and builds benevolent alignment.
- **Rain** relieves thirst and grows nearby food supplies.
- **Smite** causes damage and fear, but reduces faith, prosperity, and benevolent alignment.
- Work replenishes food and prosperity. A healthy, faithful settlement can attract new followers, up to its housing capacity.
- A four-minute day/night cycle changes lighting and sends villagers to shelter at night.

Neglect has consequences: unmet needs reduce faith and can eventually kill villagers. If the population reaches zero, a game-over overlay offers a clean restart with **R** or its button. The prototype is intentionally systemic rather than a full content-complete game.

## Structure

```text
scenes/
  main.tscn                 Composition root and system wiring
  world.tscn                Terrain, resources, and settlement
  villager.tscn             Reusable autonomous villager
  hud.tscn                  CanvasLayer UI root
scripts/
  core/
    game.gd                 Input, selection, and top-level coordination
    game_state.gd           Autoloaded mana/belief/time/miracle state
  data/
    miracle_definition.gd   Data-only miracle Resource
    bless.tres
    rain.tres
    smite.tres
  entities/
    villager.gd             Needs and utility-driven state machine
  systems/
    villager_manager.gd     Population, collective belief, growth, work
    miracle_system.gd       Area-of-effect miracle resolution
  world/
    world.gd                Deterministic prototype world
    world_resource.gd       Food/water/wood interaction points
    settlement.gd           Shrine, shelter, and housing anchor
    camera_rig.gd           Pan, zoom, limits, and camera shake
    day_night.gd            Daily color grading
  effects/
    miracle_effect.gd       Asset-free miracle visuals
  ui/
    hud.gd                  Stats, miracle bar, messages, inspector
    god_cursor.gd           Miracle radius and cooldown cursor
```

## Extend

- **Add a miracle:** create a `MiracleDefinition` `.tres`, register its path in `GameState.MIRACLE_PATHS`, then handle its effect in `miracle_system.gd`, `villager.gd`, and `miracle_effect.gd`.
- **Add a need or behavior:** extend the villager state enum and utility choices in `_choose_state()`; keep global rewards in `villager_manager.gd` rather than coupling villagers directly to the HUD.
- **Replace the prototype art:** swap the deterministic drawing in `world.gd` and `world_resource.gd` for tilemaps/sprites. AI uses resource groups, `get_bounds()`, `clamp_to_bounds()`, and `get_work_position()` rather than drawing code or hardcoded coordinates. World dimensions and key anchors are exported on `world.gd`.
- **Add construction:** wood resources and settlement housing capacity are already separated as extension points.

All visuals are drawn with Godot canvas primitives; no external art or audio dependencies are required.
