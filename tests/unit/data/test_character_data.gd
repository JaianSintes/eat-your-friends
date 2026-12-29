class_name TestCharacterData
extends GdUnitTestSuite

const GDD: String = "res://docs/GDD.md"
const INGREDIENTS: Array[String] = ["mushroom", "potato", "carrot", "steak"]


## Their bodies are looked at with the sizes.
func test_every_ingredient_has_the_values_of_annex_a() -> void:
	var rows: Array[PackedStringArray] = DocumentTable.rows_after(GDD, "A.2 `CharacterData`")
	for id: String in INGREDIENTS:
		var fields: Dictionary = DocumentTable.fields_in(rows, 0)
		if id == "steak":
			fields["captures_to_eliminate"] = DocumentTable.exception_in(
				rows, 0, "captures_to_eliminate", "Filete"
			)
		_assert_fields(id, fields)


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
		var problems: PackedStringArray = _load(id).find_problems(id == "chef")
		assert_array(problems).override_failure_message(id).is_empty()


func test_each_missing_field_of_an_ingredient_is_reported() -> void:
	_assert_missing_fields_are_reported("potato", false)


func test_each_missing_field_of_the_chef_is_reported() -> void:
	_assert_missing_fields_are_reported("chef", true)


func test_an_ingredient_is_not_a_valid_chef_nor_the_other_way_round() -> void:
	assert_array(_load("potato").find_problems(true)).is_not_empty()
	assert_array(_load("chef").find_problems(false)).is_not_empty()


func test_only_the_ingredients_jump() -> void:
	var potato: CharacterData = _load("potato").duplicate()
	potato.can_jump = false
	assert_array(potato.find_problems(false)).has_size(1)
	var chef: CharacterData = _load("chef").duplicate()
	chef.can_jump = true
	assert_array(chef.find_problems(true)).has_size(1)


func test_a_sprint_slower_than_walking_is_reported() -> void:
	var potato: CharacterData = _load("potato").duplicate()
	potato.sprint_speed = potato.walk_speed - 1.0
	assert_array(potato.find_problems(false)).has_size(1)


func test_a_camera_outside_the_body_is_reported() -> void:
	var chef: CharacterData = _load("chef").duplicate()
	chef.camera_height = chef.body_height
	assert_array(chef.find_problems(true)).has_size(1)


func test_a_character_without_its_models_is_reported() -> void:
	for field: String in ["model", "squat", "cooked_model"]:
		for id: String in ["potato", "chef"]:
			var character: CharacterData = _load(id).duplicate()
			character.set(field, null)
			# Nobody rescues the chef, so it is never cooked.
			var is_needed: bool = id != "chef" or field != "cooked_model"
			assert_int(character.find_problems(id == "chef").size()).is_equal(int(is_needed))


func _assert_missing_fields_are_reported(id: String, is_chef: bool) -> void:
	for field: String in DocumentTable.exported_fields(_load(id)):
		var character: CharacterData = _load(id).duplicate()
		var value: float = character.get(field)
		if value == 0.0:
			continue
		character.set(field, type_convert(0, typeof(character.get(field))))
		var problems: String = "\n".join(character.find_problems(is_chef))
		assert_str(problems).contains(field)


func _load(id: String) -> CharacterData:
	return load("res://data/characters/%s.tres" % id)


func _assert_fields(id: String, fields: Dictionary) -> void:
	assert_dict(fields).is_not_empty()
	var character: CharacterData = _load(id)
	for field: String in fields:
		var value: float = character.get(field)
		var expected: float = fields[field]
		assert_float(value).override_failure_message("%s.%s" % [id, field]).is_equal(expected)
