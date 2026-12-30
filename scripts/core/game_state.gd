extends Node

## Autoloaded session state. Gameplay systems write through this node and UI
## listens to its signals, keeping simulation and presentation decoupled.
const MiracleDefinition = preload("res://scripts/data/miracle_definition.gd")

signal stats_changed
signal miracle_selected(index: int, definition: MiracleDefinition)
signal miracle_cast(definition: MiracleDefinition, world_position: Vector2)
signal message_posted(text: String)
signal pause_changed(paused: bool)
signal day_changed(day: int)
signal game_over_changed(active: bool)

const MIRACLE_PATHS: Array[String] = [
	"res://scripts/data/bless.tres",
	"res://scripts/data/rain.tres",
	"res://scripts/data/smite.tres",
]
const MAX_MANA := 100.0
const DAY_LENGTH_SECONDS := 240.0

var mana := 90.0
var belief := 35.0
var prosperity := 45.0
var alignment := 0.0 # -100 wrathful, +100 benevolent
var day := 1
var time_of_day := 8.0
var is_paused := false
var game_over := false
var miracles: Array[MiracleDefinition] = []
var selected_index := 0
var selected_miracle: MiracleDefinition

var _cooldowns: Dictionary = {}
var _stats_timer := 0.0


func _ready() -> void:
	for path in MIRACLE_PATHS:
		var definition := load(path) as MiracleDefinition
		if definition != null:
			miracles.append(definition)
	if not miracles.is_empty():
		selected_miracle = miracles[0]


func _process(delta: float) -> void:
	if is_paused or game_over:
		return

	for id in _cooldowns.keys():
		_cooldowns[id] = maxf(0.0, float(_cooldowns[id]) - delta)
		if float(_cooldowns[id]) <= 0.0:
			_cooldowns.erase(id)

	time_of_day += delta * 24.0 / DAY_LENGTH_SECONDS
	if time_of_day >= 24.0:
		time_of_day -= 24.0
		day += 1
		day_changed.emit(day)
		message_posted.emit("Day %d begins. Your followers await your guidance." % day)

	# Belief is the engine of divine power: a faithful village restores mana.
	mana = minf(MAX_MANA, mana + delta * (1.0 + belief * 0.03))
	prosperity = maxf(0.0, prosperity - delta * 0.025)

	_stats_timer += delta
	if _stats_timer >= 0.1:
		_stats_timer = 0.0
		stats_changed.emit()


func select_miracle(index: int) -> void:
	if game_over:
		return
	if index < 0 or index >= miracles.size():
		return
	selected_index = index
	selected_miracle = miracles[index]
	miracle_selected.emit(selected_index, selected_miracle)
	stats_changed.emit()


func can_cast(definition: MiracleDefinition) -> Dictionary:
	if definition == null:
		return {"ok": false, "reason": "No miracle selected."}
	if game_over:
		return {"ok": false, "reason": "Your civilization has fallen. Press R to restart."}
	if is_paused:
		return {"ok": false, "reason": "Time is paused. Press Space to resume."}
	var remaining := get_cooldown(definition)
	if remaining > 0.0:
		return {"ok": false, "reason": "%s is recharging (%.1fs)." % [definition.display_name, remaining]}
	if belief < definition.belief_required:
		return {"ok": false, "reason": "%s requires %.0f belief." % [definition.display_name, definition.belief_required]}
	if mana < definition.mana_cost:
		return {"ok": false, "reason": "Not enough mana. Let your followers worship."}
	return {"ok": true, "reason": ""}


func try_cast(definition: MiracleDefinition, world_position: Vector2) -> bool:
	var check := can_cast(definition)
	if not bool(check.ok):
		message_posted.emit(str(check.reason))
		return false

	mana -= definition.mana_cost
	_cooldowns[definition.id] = definition.cooldown
	miracle_cast.emit(definition, world_position)
	stats_changed.emit()
	return true


func get_cooldown(definition: MiracleDefinition) -> float:
	if definition == null or not _cooldowns.has(definition.id):
		return 0.0
	return float(_cooldowns[definition.id])


func set_belief(value: float) -> void:
	belief = clampf(value, 0.0, 100.0)


func register_worship(amount: float) -> void:
	# Both love and fear can fuel a god; alignment changes how villagers act.
	var devotion_multiplier := 1.0 + absf(alignment) / 150.0
	mana = minf(MAX_MANA, mana + amount * devotion_multiplier)


func add_prosperity(amount: float) -> void:
	prosperity = clampf(prosperity + amount, 0.0, 100.0)


func adjust_alignment(amount: float) -> void:
	alignment = clampf(alignment + amount, -100.0, 100.0)


func alignment_label() -> String:
	if alignment >= 25.0:
		return "Benevolent"
	if alignment <= -25.0:
		return "Wrathful"
	return "Unproven"


func toggle_pause() -> void:
	if game_over:
		return
	is_paused = not is_paused
	pause_changed.emit(is_paused)
	stats_changed.emit()


func trigger_game_over() -> void:
	if game_over:
		return
	game_over = true
	is_paused = true
	belief = 0.0
	game_over_changed.emit(true)
	pause_changed.emit(true)
	message_posted.emit("Your civilization has fallen. Press R or use Restart to begin again.")
	stats_changed.emit()


func reset() -> void:
	mana = 90.0
	belief = 35.0
	prosperity = 45.0
	alignment = 0.0
	day = 1
	time_of_day = 8.0
	is_paused = false
	game_over = false
	_cooldowns.clear()
	_stats_timer = 0.0
	selected_index = 0
	if not miracles.is_empty():
		selected_miracle = miracles[0]
	game_over_changed.emit(false)
	pause_changed.emit(false)
	if selected_miracle != null:
		miracle_selected.emit(selected_index, selected_miracle)
	stats_changed.emit()


func post_message(text: String) -> void:
	message_posted.emit(text)
