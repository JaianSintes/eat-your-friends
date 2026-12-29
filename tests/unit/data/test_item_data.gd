class_name TestItemData
extends GdUnitTestSuite
## The catalogue of the objects (GDD, Annex A.6).

const GDD: String = "res://docs/GDD.md"
const YES: String = "Sí"
const BREAKS: String = "Se rompe"
const STAINS: String = "Mancha"


func test_the_catalogue_is_the_one_of_annex_a() -> void:
	var rows: Array[PackedStringArray] = DocumentTable.rows_after(GDD, "A.6 `ItemData`")
	var ids: Array[StringName] = []
	for row: PackedStringArray in rows:
		for id: String in DocumentTable.names_in(row[0]):
			ids.append(StringName(id))
			assert_dict(GameConfig.items).contains_keys([StringName(id)])
			var item: ItemData = GameConfig.items[StringName(id)]
			(
				assert_array([item.is_for_chef, item.is_for_ingredients, item.is_loud])
				. override_failure_message(id)
				. is_equal([row[1] == YES, row[2] == YES, row[3] == YES])
			)
			(
				assert_array([item.does_break, item.does_stain()])
				. override_failure_message(id)
				. is_equal([row[4] == BREAKS, row[4] == STAINS])
			)
	assert_array(GameConfig.items.keys()).contains_exactly_in_any_order(ids)


func test_all_of_them_are_valid_and_have_a_name() -> void:
	for id: StringName in GameConfig.items:
		assert_array(GameConfig.items[id].find_problems()).is_empty()
		var key: String = ItemData.name_key_of(id)
		assert_str(tr(key)).override_failure_message(key).is_not_equal(key)


func test_problems_are_reported() -> void:
	var item: ItemData = ItemData.new()
	assert_array(item.find_problems()).is_empty()
	item.is_for_chef = false
	item.is_for_ingredients = false
	item.size = Vector3(0.0, 1.0, 1.0)
	assert_array(item.find_problems()).has_size(2)


func test_each_side_has_its_own() -> void:
	var fuse: ItemData = GameConfig.items[&"fuse"]
	assert_bool(fuse.is_for(false)).is_true()
	assert_bool(fuse.is_for(true)).is_false()
	assert_bool(GameConfig.items[&"trap"].is_for(true)).is_true()
	assert_bool(GameConfig.items[&"trap"].is_for(false)).is_false()
