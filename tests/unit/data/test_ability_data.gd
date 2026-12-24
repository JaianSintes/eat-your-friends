class_name TestAbilityData
extends GdUnitTestSuite

const GDD: String = "res://docs/GDD.md"
## Names of the document.
const NAMES: Dictionary[StringName, String] = {
	&"camouflage": "Camuflaje", &"roll": "Rodar", &"vision": "Visión", &"dash": "Embestida"
}


func test_every_ability_has_the_values_of_annex_a() -> void:
	var rows: Array[PackedStringArray] = DocumentTable.rows_after(GDD, "A.4 `AbilityData`")
	for id: StringName in NAMES:
		var own: Array[PackedStringArray] = rows.filter(
			func(row: PackedStringArray) -> bool: return row[0] == NAMES[id]
		)
		var fields: Dictionary = DocumentTable.fields_in(own, 1)
		assert_array(AbilityData.FIELDS[id]).contains_exactly_in_any_order(
			fields.keys().map(func(field: String) -> StringName: return StringName(field))
		)
		for field: String in fields:
			var value: float = _load(id).get(field)
			var expected: float = fields[field]
			assert_float(value).override_failure_message("%s.%s" % [id, field]).is_equal(expected)


func test_every_ingredient_has_one() -> void:
	assert_array(GameConfig.ABILITIES.values()).contains_exactly_in_any_order(NAMES.keys())
	assert_array(GameConfig.ABILITIES.keys()).contains_exactly_in_any_order(
		GameConfig.CHARACTERS.slice(1)
	)


func test_the_values_of_the_game_are_valid() -> void:
	for id: StringName in NAMES:
		assert_array(_load(id).find_problems(id)).override_failure_message(id).is_empty()


func test_each_missing_field_is_reported() -> void:
	for id: StringName in NAMES:
		for field: StringName in AbilityData.FIELDS[id]:
			for wrong: float in [0.0, -1.0, NAN]:
				var ability: AbilityData = _load(id).duplicate()
				ability.set(field, wrong)
				assert_str("\n".join(ability.find_problems(id))).contains(field)


func test_a_field_of_another_ability_is_reported() -> void:
	assert_str("\n".join(_load(&"vision").find_problems(&"dash"))).contains("radius")


func test_a_roll_faster_on_the_flat_than_its_limit_is_reported() -> void:
	var roll: AbilityData = _load(&"roll").duplicate()
	roll.flat_speed = roll.max_speed + 1.0
	assert_array(roll.find_problems(&"roll")).has_size(1)


func _load(id: StringName) -> AbilityData:
	return load("res://data/abilities/%s.tres" % id)
