class_name DocumentTable
extends RefCounted
## Reads the tables of the documents, so that the tests compare the data with their source.


## Rows of the first table after a heading, without the header. One array of cells for each.
static func rows_after(path: String, heading: String) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var is_inside: bool = false
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("#") and line.contains(heading):
			is_inside = true
		elif is_inside and line.begins_with("|"):
			var cells: PackedStringArray = []
			for cell: String in line.strip_edges().trim_prefix("|").trim_suffix("|").split("|"):
				cells.append(cell.strip_edges())
			rows.append(cells)
		elif is_inside and not rows.is_empty():
			break
	return rows.slice(2)


## Texts between backticks.
static func names_in(cell: String) -> PackedStringArray:
	var names: PackedStringArray = []
	var parts: PackedStringArray = cell.split("`")
	for index: int in range(1, parts.size(), 2):
		names.append(parts[index])
	return names


## Values of the rows of Annex A by field. A field with several values gives an array.
static func fields_in(rows: Array[PackedStringArray], first_column: int) -> Dictionary:
	var fields: Dictionary = {}
	for row: PackedStringArray in rows:
		var names: PackedStringArray = names_in(row[first_column])
		# What is between brackets is a note, and the decimal separator is a comma.
		var text: String = row[first_column + 1].get_slice("(", 0).replace(",", ".")
		var values: PackedFloat64Array = []
		for value: String in text.split("/"):
			values.append(1.0 if value.strip_edges() == "Sí" else value.to_float())
		for index: int in names.size():
			if names.size() == 1 and values.size() > 1:
				fields[names[index]] = values
			else:
				fields[names[index]] = values[index]
	return fields


## Value of a field for one character, written as a note: 2 (Filete: 3).
static func exception_in(
	rows: Array[PackedStringArray], first_column: int, field: String, character: String
) -> float:
	for row: PackedStringArray in rows:
		if names_in(row[first_column]).has(field):
			return row[first_column + 1].get_slice(character + ":", 1).to_float()
	return 0.0


## Names of the exported variables of a resource, without the ones that hold another resource,
## such as a model: the documents only list values.
static func exported_fields(resource: Resource) -> PackedStringArray:
	var names: PackedStringArray = []
	for property: Dictionary in resource.get_property_list():
		var usage: int = property["usage"]
		var is_exported: bool = (
			usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE
		)
		if is_exported and property["type"] != TYPE_OBJECT:
			var field: String = property["name"]
			names.append(field)
	return names
