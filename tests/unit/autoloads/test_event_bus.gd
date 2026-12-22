class_name TestEventBus
extends GdUnitTestSuite


func test_it_declares_exactly_the_events_of_the_document() -> void:
	var documented: Dictionary = {}
	for row: PackedStringArray in DocumentTable.rows_after(
		"res://docs/TECH_SPEC.md", "6. EventBus"
	):
		var names: PackedStringArray = DocumentTable.names_in(row[0])
		# A row with two events has either the data of each one or the same for both.
		var data: PackedStringArray = row[1].split(" / ")
		for index: int in names.size():
			documented[names[index]] = _count_data(data[mini(index, data.size() - 1)])
	var script: Script = load("res://autoloads/event_bus.gd")
	var declared: Dictionary = {}
	for event: Dictionary in script.get_script_signal_list():
		var parameters: Array = event["args"]
		declared[event["name"]] = parameters.size()
	assert_dict(documented).is_not_empty()
	assert_dict(declared).is_equal(documented)


func _count_data(cell: String) -> int:
	return 0 if cell.strip_edges() == "—" else cell.get_slice("(", 0).split(",").size()
