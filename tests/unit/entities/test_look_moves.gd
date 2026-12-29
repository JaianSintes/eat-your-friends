class_name TestLookMoves
extends GdUnitTestSuite
## Which animation is seen, and when (GDD §10.2).

const FRAME: float = 1.0 / 60.0
const DATA: CharacterData = preload("res://data/characters/mushroom.tres")

var _moves: LookMoves


func before_test() -> void:
	_moves = LookMoves.new(DATA)


## With short legs, faster than the animation was made.
func test_it_goes_as_fast_as_the_body() -> void:
	var one: float = 1.0 / DATA.model_scale
	# Speed, crouched, animation and rate.
	var cases: Array[Array] = [
		[0.0, false, LookMoves.IDLE, 1.0],
		[DATA.walk_speed, false, LookMoves.WALK, one],
		[DATA.sprint_speed, false, LookMoves.SPRINT, one],
		[0.0, true, LookMoves.CROUCH, 1.0],
		[DATA.crouch_speed * 0.5, true, LookMoves.CROUCH_WALK, one * 0.5],
	]
	for case: Array in cases:
		var speed: float = case[0]
		var rate: float = case[3]
		_moves.is_crouched = case[1]
		_moves.advance(FRAME, speed, 0.0)
		assert_str(_moves.animation).is_equal(case[2])
		assert_float(_moves.rate).is_equal_approx(rate, 0.001)


## The chef has only one speed standing, and it is not in its data.
func test_who_has_somebody_in_its_arms_does_not_let_go() -> void:
	const CHEF: CharacterData = preload("res://data/characters/chef.tres")
	var speed: float = GameConfig.balance.chef_speed_by_phase[0]
	_moves = LookMoves.new(CHEF)
	_moves.is_loaded = true
	for is_crouched: bool in [false, true]:
		_moves.is_crouched = is_crouched
		_advance(FRAME)
		assert_str(_moves.animation).is_equal(LookMoves.CARRY)
		_advance(FRAME, speed)
		assert_array([_moves.animation, _moves.rate]).is_equal([LookMoves.CARRY_WALK, 1.0])
	_moves.is_airborne = true
	_advance(FRAME, 0.0, -4.0)
	assert_str(_moves.animation).is_equal(LookMoves.CARRY)


func test_it_jumps_falls_and_lands() -> void:
	_moves.is_airborne = true
	_advance(0.3, 0.0, 4.0)
	assert_str(_moves.animation).is_equal(LookMoves.JUMP)
	_advance(0.3, 0.0, -4.0)
	assert_str(_moves.animation).is_equal(LookMoves.FALL)
	_moves.is_airborne = false
	_advance(FRAME)
	assert_str(_moves.animation).is_equal(LookMoves.LAND)
	_advance(0.3)
	assert_str(_moves.animation).is_equal(LookMoves.IDLE)


func test_who_lands_running_goes_on_running() -> void:
	_moves.is_airborne = true
	_advance(0.5, DATA.sprint_speed, -4.0)
	_moves.is_airborne = false
	_advance(FRAME * 2.0, DATA.sprint_speed)
	assert_str(_moves.animation).is_equal(LookMoves.SPRINT)


## A step of the stairs.
func test_a_short_fall_has_no_landing() -> void:
	_moves.is_airborne = true
	_advance(0.1, 0.0, -1.0)
	_moves.is_airborne = false
	_advance(FRAME)
	assert_str(_moves.animation).is_equal(LookMoves.IDLE)


## The chef carries it from one place to another, and it kicks all the same.
func test_what_the_match_says_goes_before_how_it_moves() -> void:
	_moves.do_once(LookMoves.GRABBED, 0.4)
	_moves.deed = LookMoves.CARRIED
	_advance(0.2, 5.0)
	assert_str(_moves.animation).is_equal(LookMoves.GRABBED)
	_advance(0.3, 5.0)
	assert_str(_moves.animation).is_equal(LookMoves.CARRIED)
	_moves.deed = &""
	_moves.is_rolling = true
	_advance(FRAME, 5.0)
	assert_str(_moves.animation).is_equal(LookMoves.ROLL)


func test_who_moves_stops_looking_far() -> void:
	_moves.do_once(LookMoves.LOOK_FAR, 1.6)
	_advance(0.5)
	assert_str(_moves.animation).is_equal(LookMoves.LOOK_FAR)
	_advance(FRAME, DATA.walk_speed)
	assert_str(_moves.animation).is_equal(LookMoves.WALK)
	_advance(FRAME)
	assert_str(_moves.animation).is_equal(LookMoves.IDLE)


func test_who_waits_gets_bored_and_waits_again() -> void:
	_advance(LookMoves.PATIENCE - 0.5)
	assert_bool(_moves.is_bored()).is_false()
	_advance(FRAME, DATA.walk_speed)
	_advance(LookMoves.PATIENCE - 0.5)
	assert_bool(_moves.is_bored()).is_false()
	_advance(1.0)
	assert_bool(_moves.is_bored()).is_true()
	_moves.do_once(LookMoves.REACTIONS[0], 1.0)
	_advance(0.5)
	assert_str(_moves.animation).is_equal(LookMoves.REACTIONS[0])
	assert_bool(_moves.is_bored()).is_false()


func _advance(seconds: float, speed: float = 0.0, rise: float = 0.0) -> void:
	for _frame: int in maxi(roundi(seconds / FRAME), 1):
		_moves.advance(FRAME, speed, rise)
