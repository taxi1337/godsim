extends Node2D

## Resolves data-driven miracle casts against villagers and world resources.
const MiracleDefinition = preload("res://scripts/data/miracle_definition.gd")
const MiracleEffect = preload("res://scripts/effects/miracle_effect.gd")
const WorldResource = preload("res://scripts/world/world_resource.gd")


func cast_selected(world_position: Vector2) -> bool:
	var definition: MiracleDefinition = GameState.selected_miracle
	if not GameState.try_cast(definition, world_position):
		return false

	var effect := MiracleEffect.new()
	effect.setup(definition)
	effect.position = world_position
	add_child(effect)

	var affected := 0
	for candidate in get_tree().get_nodes_in_group("villagers"):
		var villager := candidate as CharacterBody2D
		if villager == null:
			continue
		if villager.global_position.distance_to(world_position) <= definition.radius:
			villager.call("receive_miracle", definition.effect, world_position, 1.0)
			affected += 1

	var affected_resources := 0
	for candidate in get_tree().get_nodes_in_group("resources"):
		var resource := candidate as WorldResource
		if resource == null:
			continue
		if resource.global_position.distance_to(world_position) > definition.radius + resource.radius:
			continue
		var change := 0.0
		match definition.effect:
			MiracleDefinition.Effect.BLESS:
				change = resource.grow(12.0)
			MiracleDefinition.Effect.RAIN:
				change = resource.grow(40.0)
			MiracleDefinition.Effect.SMITE:
				change = resource.consume(25.0)
		if change > 0.0:
			affected_resources += 1

	# Empty casts still spend mana and time, but cannot farm alignment or
	# prosperity without affecting the world.
	if affected > 0 or affected_resources > 0:
		match definition.effect:
			MiracleDefinition.Effect.BLESS:
				GameState.adjust_alignment(3.0)
				GameState.add_prosperity(4.0)
			MiracleDefinition.Effect.RAIN:
				GameState.adjust_alignment(1.0)
				GameState.add_prosperity(2.0)
			MiracleDefinition.Effect.SMITE:
				GameState.adjust_alignment(-12.0)
				GameState.add_prosperity(-10.0)
		GameState.post_message("%s answered your call. %d follower(s) and %d resource(s) affected." % [
			definition.display_name, affected, affected_resources,
		])
	else:
		GameState.post_message("%s found no targets. Mana was still spent." % definition.display_name)
	return true
