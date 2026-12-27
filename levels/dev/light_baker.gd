@tool
extends Node
## Calculates the light of the level when the editor opens this scene with --bake-light. Use
## tools/bake_light.py: Godot can only do it inside the editor and has no command for it.

const ARGUMENT: String = "--bake-light"
const LEVEL: String = "res://levels/kitchen/kitchen.tscn"
const RESULT: String = "res://levels/kitchen/kitchen.lmbake"
## Its button. This word is the same in every language of the editor.
const BUTTON: String = "lightmap"
## Seconds for the editor to open the scene and show the button.
const PATIENCE: float = 2.0


func _ready() -> void:
	if not Engine.is_editor_hint() or not OS.get_cmdline_user_args().has(ARGUMENT):
		return
	# It cannot live in this scene, because the level is going to take its place.
	var window: Node = _editor().call(&"get_base_control")
	if get_parent() != window:
		var worker: Node = Node.new()
		worker.set_script(get_script())
		window.add_child.call_deferred(worker)
		return
	await _wait()
	_editor().call(&"open_scene_from_path", LEVEL)
	await _wait()
	var level: Node = _editor().call(&"get_edited_scene_root")
	var light: LightmapGI = level.get_node("Lightmap")
	_set_owner(level, level)
	var selection: Object = _editor().call(&"get_selection")
	selection.call(&"clear")
	selection.call(&"add_node", light)
	_editor().call(&"edit_node", light)
	await _wait()
	var before: int = FileAccess.get_modified_time(RESULT)
	_press_the_button()
	await _wait()
	if FileAccess.get_modified_time(RESULT) == before:
		# Nothing is saved: with the new fingerprint, the old light would look like the right one.
		push_error("The light has not been calculated")
		get_tree().quit()
		return
	_set_owner(level, null)
	light.light_data = load(RESULT)
	light.set(&"baked_from", light.call(&"fingerprint"))
	_editor().call(&"mark_scene_as_unsaved")
	var error: int = _editor().call(&"save_scene")
	if error == OK:
		print("BAKE_DONE %d meshes" % light.light_data.get_user_count())
	get_tree().quit()


## By its name: it does not exist in the exported game.
func _editor() -> Object:
	return Engine.get_singleton(&"EditorInterface")


func _wait() -> void:
	await get_tree().create_timer(PATIENCE).timeout


## The editor ignores what has no owner, and the pieces of a block have none, so that they are not
## saved in the scene.
func _set_owner(level: Node, new_owner: Node) -> void:
	for body: Node in level.find_children("*", "StaticBody3D", true, false):
		if body is LevelBlock:
			for part: Node in body.get_children(true):
				if part.owner == null or part.owner == level:
					if part is MeshInstance3D or part.name == &"Pieces":
						part.owner = new_owner
						for piece: Node in part.get_children(true):
							piece.owner = new_owner


func _press_the_button() -> void:
	var base: Node = _editor().call(&"get_base_control")
	for node: Node in base.find_children("*", "Button", true, false):
		var button: Button = node
		var is_it: bool = button.text.to_lower().contains(BUTTON) and not button is OptionButton
		if not is_it or not button.is_visible_in_tree():
			continue
		button.pressed.emit()
		# The first time it asks where to save it.
		for node_of_it: Node in button.find_children("*", "EditorFileDialog", true, false):
			var dialog: Window = node_of_it
			if dialog.visible:
				dialog.hide()
				dialog.emit_signal(&"file_selected", RESULT)
		return
	push_error("The button of the lightmap is not there")
