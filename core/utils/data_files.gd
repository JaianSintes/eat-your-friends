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


## Puts every resource of that folder in its dictionary, and says what is wrong with them.
static func fill(folder: String, into: Dictionary) -> PackedStringArray:
	into.clear()
	var problems: PackedStringArray = []
	var found: Dictionary[StringName, Resource] = load_all(folder)
	for id: StringName in found:
		into[id] = found[id]
		var its_problems: PackedStringArray = found[id].call(&"find_problems")
		problems.append_array(with_path(folder.path_join(id), its_problems))
	return problems


## The same problems, saying where they are.
static func with_path(path: String, problems: PackedStringArray) -> PackedStringArray:
	var result: PackedStringArray = []
	for problem: String in problems:
		result.append("%s: %s" % [path, problem])
	return result
