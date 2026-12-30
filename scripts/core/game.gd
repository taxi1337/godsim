extends Node2D

## Composition root: owns input and selection, while child systems own their
## respective simulation domains.
const MiracleDefinition = preload("res://scripts/data/miracle_definition.gd")

var hud
var villager_manager
var miracle_system
var camera_rig
var selected_villager: Node


func _ready() -> void:
	hud = $HUD
	villager_manager = $Villagers
	miracle_system = $MiracleSystem
	camera_rig = $CameraRig
	hud.setup(villager_manager)
	hud.inspection_close_requested.connect(clear_selection)
	hud.restart_requested.connect(restart_game)
	GameState.miracle_cast.connect(_on_miracle_cast)
	GameState.post_message("Guide your people. Meet their needs, earn belief, and shape your legend.")


func _process(_delta: float) -> void:
	if is_instance_valid(selected_villager) and selected_villager.is_queued_for_deletion():
		clear_selection()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and GameState.game_over:
		get_viewport().set_input_as_handled()
		restart_game()
		return
	if event.is_action_pressed("miracle_1"):
		GameState.select_miracle(0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("miracle_2"):
		GameState.select_miracle(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("miracle_3"):
		GameState.select_miracle(2)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_pause"):
		GameState.toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		clear_selection()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			miracle_system.cast_selected(get_global_mouse_position())
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			var villager: Node = villager_manager.get_nearest(get_global_mouse_position())
			select_villager(villager)
			get_viewport().set_input_as_handled()


func restart_game() -> void:
	if not GameState.game_over:
		return
	GameState.reset()
	# Let the current input/UI callback finish before replacing the scene.
	call_deferred("_reload_after_restart")


func _reload_after_restart() -> void:
	get_tree().reload_current_scene()


func select_villager(villager: Node) -> void:
	if is_instance_valid(selected_villager):
		selected_villager.set_selected(false)
	selected_villager = villager
	if is_instance_valid(selected_villager):
		selected_villager.set_selected(true)
		hud.show_inspector(selected_villager)
	else:
		selected_villager = null
		hud.clear_inspector()


func clear_selection() -> void:
	select_villager(null)


func _on_miracle_cast(definition: MiracleDefinition, _world_position: Vector2) -> void:
	match definition.effect:
		MiracleDefinition.Effect.BLESS:
			camera_rig.add_trauma(0.12)
		MiracleDefinition.Effect.RAIN:
			camera_rig.add_trauma(0.08)
		MiracleDefinition.Effect.SMITE:
			camera_rig.add_trauma(0.72)
