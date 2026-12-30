extends Resource
class_name MiracleDefinition

## Data-only description of a miracle. Add new .tres files and register them
## in GameState.MIRACLE_PATHS without changing the casting code.
enum Effect { BLESS, RAIN, SMITE }

@export var id: String = ""
@export var display_name: String = "Miracle"
@export_multiline var description: String = ""
@export var effect: Effect = Effect.BLESS
@export var mana_cost: float = 10.0
@export var belief_required: float = 0.0
@export var cooldown: float = 1.0
@export var radius: float = 120.0
@export var color: Color = Color.WHITE
