class_name TestTaskRules
extends GdUnitTestSuite
## Which tasks are completed, and where they are drawn.

const SIZES: Dictionary[StringName, int] = {
	TaskDraw.FUSE_ITEM: 4,
	TaskDraw.FUSE_PANEL: 2,
	TaskDraw.GRATE: 3,
	TaskDraw.LIFT_LEVER: 2,
	TaskDraw.SWITCH: 4,
}
const DRAWS: int = 200


func test_a_task_is_completed_only_once_and_in_any_order() -> void:
	var board: TaskBoard = TaskBoard.new()
	assert_bool(board.complete(TaskBoard.TWIN_SWITCHES)).is_true()
	assert_bool(board.complete(TaskBoard.FUSE)).is_true()
	assert_bool(board.complete(TaskBoard.FUSE)).is_false()
	assert_int(board.count()).is_equal(2)
	assert_bool(board.is_completed(TaskBoard.FUSE)).is_true()
	assert_bool(board.is_completed(TaskBoard.GRATE)).is_false()


func test_a_task_that_does_not_exist_is_not_completed() -> void:
	var board: TaskBoard = TaskBoard.new()
	assert_bool(board.complete(&"dishes")).is_false()
	assert_int(board.count()).is_equal(0)


func test_there_are_as_many_tasks_as_the_exit_needs() -> void:
	assert_int(TaskBoard.ALL.size()).is_equal(GameConfig.balance.tasks_required)


func test_the_same_number_draws_the_same_places() -> void:
	for number: int in 20:
		assert_dict(TaskDraw.draw(number, SIZES)).is_equal(TaskDraw.draw(number, SIZES))


func test_every_place_can_be_drawn_and_none_is_repeated() -> void:
	var seen: Dictionary[StringName, Dictionary] = {}
	for number: int in DRAWS:
		var drawn: Dictionary[StringName, PackedInt32Array] = TaskDraw.draw(number, SIZES)
		for group: StringName in SIZES:
			assert_int(drawn[group].size()).is_equal(TaskDraw.USED[group])
			for index: int in drawn[group]:
				assert_int(drawn[group].count(index)).is_equal(1)
				seen.get_or_add(group, {})[index] = true
	for group: StringName in SIZES:
		var indices: Array = seen[group].keys()
		indices.sort()
		assert_array(indices).is_equal(range(SIZES[group]))


func test_a_level_without_places_has_no_tasks() -> void:
	var nothing: Dictionary[StringName, int] = {}
	for chosen: PackedInt32Array in TaskDraw.draw(1, nothing).values():
		assert_int(chosen.size()).is_equal(0)
