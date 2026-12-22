class_name TestBalanceConfig
extends GdUnitTestSuite

const PATH: String = "res://data/balance/balance_config.tres"

var _balance: BalanceConfig


func before_test() -> void:
	_balance = (load(PATH) as BalanceConfig).duplicate()


func test_every_field_has_the_value_of_annex_a() -> void:
	var fields: Dictionary = DocumentTable.fields_in(
		DocumentTable.rows_after("res://docs/GDD.md", "A.1 `BalanceConfig`"), 1
	)
	var exported: PackedStringArray = DocumentTable.exported_fields(_balance)
	assert_array(exported).contains_exactly_in_any_order(fields.keys())
	for field: String in fields:
		var expected: Variant = fields[field]
		if expected is PackedFloat64Array:
			assert_array(_balance.get(field)).override_failure_message(field).is_equal(expected)
		else:
			var value: float = _balance.get(field)
			var number: float = expected
			assert_float(value).override_failure_message(field).is_equal(number)


func test_the_values_of_the_game_are_valid() -> void:
	assert_array(_balance.find_problems()).is_empty()


func test_an_empty_config_reports_every_field() -> void:
	var problems: String = "\n".join(BalanceConfig.new().find_problems())
	for field: String in DocumentTable.exported_fields(_balance):
		assert_str(problems).contains(field)


func test_each_phase_needs_its_value() -> void:
	_balance.smell_radius_by_phase = [10.0, 13.0]
	assert_array(_balance.find_problems()).has_size(1)


func test_zero_is_only_valid_where_it_means_something() -> void:
	_balance.smell_wall_radius_by_phase = [0.0, 0.0, 0.0]
	assert_array(_balance.find_problems()).is_empty()
	_balance.smell_cooldown_by_phase = [30.0, 0.0, 12.0]
	assert_array(_balance.find_problems()).has_size(1)


func test_the_hunger_phases_must_be_in_order() -> void:
	_balance.hunger_phase_start = [720.0, 360.0, 0.0]
	assert_array(_balance.find_problems()).has_size(1)


func test_inverted_radii_are_reported() -> void:
	_balance.voice_clear_radius = _balance.voice_max_radius + 1.0
	assert_array(_balance.find_problems()).has_size(1)
