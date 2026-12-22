class_name TestEventBus
extends GdUnitTestSuite


func test_it_declares_exactly_the_events_of_the_document() -> void:
	var documented: PackedStringArray = []
	for row: PackedStringArray in DocumentTable.rows_after(
		"res://docs/TECH_SPEC.md", "6. EventBus"
	):
		documented.append_array(DocumentTable.names_in(row[0]))
	var script: Script = load("res://autoloads/event_bus.gd")
	var declared: PackedStringArray = []
	for event: Dictionary in script.get_script_signal_list():
		var event_name: String = event["name"]
		declared.append(event_name)
	assert_array(documented).is_not_empty()
	assert_array(declared).contains_exactly_in_any_order(documented)
