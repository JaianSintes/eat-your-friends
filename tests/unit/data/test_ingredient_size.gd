class_name TestIngredientSize
extends GdUnitTestSuite
## The sizes among which the author chooses (GDD §4.1).

const GDD: String = "res://docs/GDD.md"
## Its columns after the one of the field.
const COLUMNS: Array[int] = [75, 65, 50]


func after_test() -> void:
	GameConfig.debug_ingredient_size = 0
	GameConfig.use_ingredient_size(GameConfig.balance.ingredient_size)


func test_each_size_has_the_values_of_the_document() -> void:
	var rows: Array[PackedStringArray] = DocumentTable.rows_after(GDD, "A.5 `IngredientSize`")
	assert_array(GameConfig.sizes.keys()).is_equal(COLUMNS)
	var fields: PackedStringArray = ["percent"]
	for row: PackedStringArray in rows:
		var field: String = DocumentTable.names_in(row[0])[0]
		fields.append(field)
		for column: int in COLUMNS.size():
			var value: float = GameConfig.sizes[COLUMNS[column]].get(field)
			var expected: float = row[column + 1].replace(",", ".").to_float()
			assert_float(value).override_failure_message(field).is_equal_approx(expected, 0.0001)
	var exported: PackedStringArray = DocumentTable.exported_fields(IngredientSize.new())
	assert_array(exported).contains_exactly_in_any_order(fields)


## Not the speeds, the jump nor the chef.
func test_only_the_body_and_the_camera_change() -> void:
	var originals: Dictionary[StringName, Dictionary] = {}
	for id: StringName in GameConfig.CHARACTERS:
		originals[id] = _values(id)
	for percent: int in GameConfig.SIZES:
		assert_bool(GameConfig.use_ingredient_size(percent)).is_true()
		assert_int(GameConfig.ingredient_size.percent).is_equal(percent)
		for id: StringName in GameConfig.CHARACTERS:
			var expected: Dictionary = originals[id].duplicate()
			if id != GameConfig.CHEF:
				for field: StringName in IngredientSize.BODY:
					expected[field] = GameConfig.sizes[percent].get(field)
				expected[&"model_scale"] = percent / 100.0
			assert_dict(_values(id)).override_failure_message(id).is_equal(expected)


func test_an_unknown_size_changes_nothing() -> void:
	assert_bool(GameConfig.use_ingredient_size(66)).is_false()
	assert_int(GameConfig.ingredient_size.percent).is_equal(GameConfig.balance.ingredient_size)


func test_only_a_debug_build_uses_another_size() -> void:
	GameConfig.debug_ingredient_size = 50
	assert_int(GameConfig.wanted_ingredient_size(true)).is_equal(50)
	assert_int(GameConfig.wanted_ingredient_size(false)).is_equal(
		GameConfig.balance.ingredient_size
	)
	GameConfig.debug_ingredient_size = 66
	assert_int(GameConfig.wanted_ingredient_size(true)).is_equal(GameConfig.balance.ingredient_size)


func test_what_is_missing_is_reported() -> void:
	var problems: String = "\n".join(IngredientSize.new().find_problems())
	for field: String in DocumentTable.exported_fields(IngredientSize.new()):
		assert_str(problems).contains(field)


func test_they_have_to_crouch_to_go_through() -> void:
	var size: IngredientSize = GameConfig.sizes[65].duplicate()
	for height: float in [size.body_height, size.body_height_crouched]:
		size.gap_height = height
		assert_array(size.find_problems()).has_size(1)


func _values(id: StringName) -> Dictionary:
	var values: Dictionary = {&"model_scale": GameConfig.characters[id].model_scale}
	for field: String in DocumentTable.exported_fields(GameConfig.characters[id]):
		values[StringName(field)] = GameConfig.characters[id].get(field)
	return values
