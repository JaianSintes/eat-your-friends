extends SceneTree
## Loads every script, scene and resource of the project, except addons.
##
## Godot 4.7 can import a project with syntax errors and still exit 0 without a
## message, so tools/verify.py runs this and requires its last line.

const EXTENSIONS: PackedStringArray = ["gd", "tscn", "tres", "gdshader"]
const SKIPPED: PackedStringArray = ["res://addons"]


func _initialize() -> void:
	var paths: PackedStringArray = []
	_collect("res://", paths)
	var failures: int = 0
	for path: String in paths:
		var resource: Resource = ResourceLoader.load(path)
		if resource == null:
			failures += 1
			print("LOAD_FAILED ", path)
	print("LOAD_ALL_DONE loaded=%d failed=%d" % [paths.size() - failures, failures])
	quit(1 if failures > 0 else 0)


func _collect(directory: String, paths: PackedStringArray) -> void:
	if directory.trim_suffix("/") in SKIPPED:
		return
	if FileAccess.file_exists(directory.path_join(".gdignore")):
		return
	for file: String in DirAccess.get_files_at(directory):
		if file.get_extension() in EXTENSIONS:
			paths.append(directory.path_join(file))
	for child: String in DirAccess.get_directories_at(directory):
		if not child.begins_with("."):
			_collect(directory.path_join(child), paths)
