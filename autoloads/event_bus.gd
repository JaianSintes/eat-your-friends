extends Node
## Global events (TECH_SPEC §6). Each machine emits them locally: the bus is not a network.
##
## The list is closed: adding one needs the table of the document in the same pull request.
## Players travel as their network ID. Phases, roles, tasks and reasons, as the identifiers
## of the documents.

@warning_ignore_start("unused_signal")
signal match_phase_changed(previous: StringName, current: StringName)
signal match_finished(outcomes: Dictionary[int, StringName])
signal match_aborted(reason: StringName)
signal role_assigned(player_id: int, role: StringName, ingredient: StringName)
signal ingredient_grabbed(player_id: int, captures: int)
signal ingredient_placed(player_id: int, post_index: int)
signal marinating_started(player_id: int, post_index: int, duration: float)
signal dish_ready(player_id: int)
signal ingredient_eaten(player_id: int)
signal ingredient_rescued(player_id: int, rescuer_id: int)
signal ingredient_eliminated(player_id: int, reason: StringName)
signal ingredient_escaped(player_id: int)
signal ingredient_knocked_down(player_id: int)
signal chef_stunned(chef_id: int, freed_id: int)
signal task_progressed(task: StringName, progress: float)
signal task_completed(task: StringName, player_ids: PackedInt32Array)
signal item_picked_up(item: StringName, player_id: int, position: Vector3)
signal item_dropped(item: StringName, player_id: int, position: Vector3)
signal item_landed(item: StringName, position: Vector3)
signal item_broken(item: StringName, player_id: int, position: Vector3)
signal player_hit(player_id: int, item: StringName, thrower_id: int)
signal hideout_moved(is_open: bool, position: Vector3)
signal trap_sprung(player_id: int, position: Vector3)
signal trap_released(player_id: int)
signal fire_stage_changed(stage: StringName)
signal extinguisher_used(position: Vector3)
signal power_changed(is_on: bool, player_id: int, position: Vector3)
signal recipe_eaten(recipe: StringName)
signal recipe_trashed(player_id: int, recipe: StringName)
signal mission_delivered(player_id: int, count: int, team_count: int)
signal exit_opened(duration: float)
signal exit_closed
signal emergency_exit_opened(seconds: float)
signal emergency_exit_closed
signal hunger_phase_changed(phase: StringName)
signal ingredients_revealed(positions: PackedVector3Array)
signal ability_activated(player_id: int, ability: StringName)
signal ability_ended(player_id: int, ability: StringName)
signal smell_started
signal smell_revealed(player_ids: PackedInt32Array)
signal player_joined(player_id: int)
signal player_left(player_id: int)
signal player_speaking_changed(player_id: int, is_speaking: bool)
signal settings_changed(setting: StringName)
signal error_reported(text_key: StringName)
@warning_ignore_restore("unused_signal")
