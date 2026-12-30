class_name DataFiles
extends RefCounted
## Reads the resources of data/ for GameConfig.


## Null if there is no such file.
static func load_one(path: String) -> Resource:
	return ResourceLoader.load(path) if ResourceLoader.exists(path) else null


## Every resource of that folder, by the name of its file.
static func load_all(folder: String) -> Dictionary[StringName, Resource]:
	var found: Dictionary[StringName, Resource] = {}
	for file: String in ResourceLoader.list_directory(folder):
		if file.get_extension() == "tres":
			found[StringName(file.get_basename())] = load_one(folder.path_join(file))
	return found


## The same problems, saying where they are.
static func with_path(path: String, problems: PackedStringArray) -> PackedStringArray:
	var result: PackedStringArray = []
	for problem: String in problems:
		result.append("%s: %s" % [path, problem])
	return result
