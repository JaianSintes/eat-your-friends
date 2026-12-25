class_name TestMovementReport
extends GdUnitTestSuite
## The share of cuts that tools/instances.py compares with its limit.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")

var _report: MovementReport
var _other: PlayerBase
var _tour: TourInput


func before_test() -> void:
	var walker: PlayerBase = _add()
	_other = _add()
	_tour = TourInput.new()
	walker.add_child(_tour)
	walker.input = _tour
	walker.is_local = true
	_report = auto_free(MovementReport.new())
	var players: Dictionary[int, PlayerBase] = {1: walker, 2: _other}
	_report.set("_players", players)
	_report.set("_duration", 60.0)


func test_the_frames_after_the_tour_do_not_count() -> void:
	# The ones before the measurement do not count either.
	_count(50, 100)
	_report._process(MovementReport.WARM_UP)
	_count(52, 200)
	_report._process(1.0)
	assert_float(_report.starved_percent()).is_equal_approx(2.0, 0.001)
	_tour.set("_next", TourInput.CORNERS.size() + 1)
	assert_bool(_tour.is_finished()).is_true()
	_report._process(1.0)
	_count(52, 1000)
	_report._process(1.0)
	assert_float(_report.starved_percent()).is_equal_approx(2.0, 0.001)


func test_without_a_tour_all_of_them_count() -> void:
	(_tour.get_parent() as PlayerBase).input = null
	_report._process(MovementReport.WARM_UP)
	_count(3, 100)
	_report._process(1.0)
	assert_float(_report.starved_percent()).is_equal_approx(3.0, 0.001)


## The end of the match can come after the longest time: tools/instances.py counts the results.
func test_it_finishes_only_once() -> void:
	_report.set_process(true)
	_report._finish()
	assert_bool(_report.is_processing()).is_false()
	# Only somebody who finishes puts them in order.
	_report.set("_speeds", PackedFloat64Array([3.0, 1.0]))
	_report._finish()
	assert_array(_report.get("_speeds")).is_equal(PackedFloat64Array([3.0, 1.0]))


func _add() -> PlayerBase:
	var player: PlayerBase = auto_free(PLAYER.instantiate())
	add_child(player)
	player.set_physics_process(false)
	return player


## What the buffer of the other player says.
func _count(starved: int, sampled: int) -> void:
	_other.sync.buffer.starved = starved
	_other.sync.buffer.sampled = sampled
