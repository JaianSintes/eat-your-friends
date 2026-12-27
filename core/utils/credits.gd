class_name Credits
extends RefCounted
## Who made what the game uses. It is read from CREDITS.md, so the screen and the file always say
## the same (CODING_GUIDELINES §10.3). The export takes these files too.

const PATH: String = "res://CREDITS.md"
const SOFTWARE: String = "## Software"
## The ones that have to go with the game and that the engine does not know.
const LICENCES: Dictionary[String, String] = {
	"GodotSteam": "res://addons/godotsteam/license.md",
	"Grandstander": "res://assets/fonts/LICENSE_OFL.txt",
}
const CELLS: int = 4


## One row of a table.
class Entry:
	extends RefCounted
	var title: String
	var author: String
	var licence: String
	var source: String
	var is_software: bool


static func read() -> Array[Entry]:
	var text: String = FileAccess.get_file_as_string(PATH)
	if text.is_empty():
		push_error("[credits] %s: %s" % [PATH, error_string(FileAccess.get_open_error())])
	return parse(text)


## The assets have one more cell, the first one, with their file.
static func parse(text: String) -> Array[Entry]:
	var entries: Array[Entry] = []
	var is_software: bool = false
	for line: String in text.split("\n"):
		is_software = is_software or line.strip_edges() == SOFTWARE
		if not line.contains("://"):
			continue
		var cells: PackedStringArray = line.strip_edges().trim_prefix("|").trim_suffix("|").split(
			"|"
		)
		if cells.size() < CELLS:
			continue
		cells = cells.slice(-CELLS)
		var entry: Entry = Entry.new()
		entry.title = cells[0].strip_edges()
		entry.author = cells[1].strip_edges()
		entry.licence = cells[2].strip_edges()
		entry.source = cells[3].strip_edges()
		entry.is_software = is_software
		entries.append(entry)
	return entries


## The whole texts of the licences that ask to go with the game: the one of the engine, the ones
## of the libraries inside it, and the ones of LICENCES.
static func licence_texts() -> String:
	var parts: PackedStringArray = ["Godot Engine\n\n" + Engine.get_license_text()]
	for owner: String in LICENCES:
		parts.append("%s\n\n%s" % [owner, FileAccess.get_file_as_string(LICENCES[owner])])
	for component: Dictionary in Engine.get_copyright_info():
		var name: String = component["name"]
		var lines: PackedStringArray = [name]
		var pieces: Array = component["parts"]
		for piece: Dictionary in pieces:
			var owners: PackedStringArray = piece["copyright"]
			lines.append("© " + "\n© ".join(owners))
			lines.append("%s" % piece["license"])
		parts.append("\n".join(lines))
	var texts: Dictionary = Engine.get_license_info()
	for id: String in texts:
		parts.append("%s\n\n%s" % [id, texts[id]])
	return "\n\n\n".join(parts)
