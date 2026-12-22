class_name TestCharacterData
extends GdUnitTestSuite

const GDD: String = "res://docs/GDD.md"
const INGREDIENTS: Array[String] = ["mushroom", "potato", "carrot", "steak"]


func test_every_ingredient_has_the_values_of_annex_a() -> void:
	var fields: Dictionary = DocumentTable.fields_in(
		DocumentTable.rows_after(GDD, "A.2 `CharacterData`"), 0
	)
	for id: String in INGREDIENTS:
		# The only exception of the table: the steak needs three captures.
		fields["captures_to_eliminate"] = 3.0 if id == "steak" else 2.0
		_assert_fields(id, fields)
		assert_bool(_load(id).can_jump).is_true()


func test_the_chef_has_the_values_of_annex_a() -> void:
	_assert_fields(
		"chef", DocumentTable.fields_in(DocumentTable.rows_after(GDD, "A.3 `CharacterData`"), 0)
	)


func test_there_are_no_fields_outside_annex_a() -> void:
	var fields: Dictionary = DocumentTable.fields_in(
		DocumentTable.rows_after(GDD, "A.2 `CharacterData`"), 0
	)
	fields.merge(DocumentTable.fields_in(DocumentTable.rows_after(GDD, "A.3 `CharacterData`"), 0))
	var exported: PackedStringArray = DocumentTable.exported_fields(CharacterData.new())
	assert_array(exported).contains_exactly_in_any_order(fields.keys())


func test_the_values_of_the_game_are_valid() -> void:
	for id: String in INGREDIENTS + ["chef"]:
		assert_array(_load(id).find_problems()).override_failure_message(id).is_empty()


func test_only_the_chef_is_never_captured() -> void:
	assert_bool(_load("chef").is_ingredient()).is_false()
	assert_bool(_load("carrot").is_ingredient()).is_true()


func test_an_ingredient_without_stamina_is_reported() -> void:
	var potato: CharacterData = _load("potato").duplicate()
	potato.stamina_duration = 0.0
	assert_array(potato.find_problems()).contains_exactly(
		["stamina_duration must be greater than 0"]
	)


func test_a_camera_outside_the_body_is_reported() -> void:
	var chef: CharacterData = _load("chef").duplicate()
	chef.camera_height = chef.body_height
	assert_array(chef.find_problems()).has_size(1)


func _load(id: String) -> CharacterData:
	return load("res://data/characters/%s.tres" % id)


func _assert_fields(id: String, fields: Dictionary) -> void:
	assert_dict(fields).is_not_empty()
	var character: CharacterData = _load(id)
	for field: String in fields:
		var value: float = character.get(field)
		var expected: float = fields[field]
		assert_float(value).override_failure_message("%s.%s" % [id, field]).is_equal(expected)
