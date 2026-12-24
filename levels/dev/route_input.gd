class_name RouteInput
extends PlayerInput
## Development: presses the keys of a fixed route, to measure the network without a person.
## --local-walk turns it on, only in debug builds. It decides nothing: it is not a bot.

const ARGUMENT: String = "--local-walk"
const LAP: float = 8.0
const SPRINT_UNTIL: float = 3.0
const CROUCH_FROM: float = 6.0
const JUMP_EVERY: float = 2.0

var _elapsed: float = 0.0
var _until_jump: float = JUMP_EVERY


## The normal keyboard and mouse, unless the command line asks for one of the routes.
static func create_if_requested() -> PlayerInput:
	var tour: TourInput = TourInput.create_if_requested()
	if tour != null:
		return tour
	var whole_match: MatchRoute = MatchRoute.create_if_requested()
	if whole_match != null:
		return whole_match
	var abilities: MatchRoute = AbilityRoute.create_if_requested()
	if abilities != null:
		return abilities
	var tasks: TaskRoute = TaskRoute.create_if_requested()
	if tasks != null:
		return tasks
	var is_requested: bool = OS.is_debug_build() and OS.get_cmdline_user_args().has(ARGUMENT)
	return RouteInput.new() if is_requested else PlayerInput.new()


func read(delta: float) -> PlayerIntent:
	_elapsed += delta
	_until_jump -= delta
	var moment: float = fmod(_elapsed, LAP)
	# In circles: the room has room for them, and the direction changes all the time.
	turn(Vector2(delta * TAU / LAP * 2.0, 0.0))
	var intent: PlayerIntent = PlayerIntent.new()
	intent.direction = Vector2(0.0, 1.0)
	intent.wants_sprint = moment < SPRINT_UNTIL
	intent.wants_crouch = moment > CROUCH_FROM
	intent.wants_jump = _until_jump <= 0.0
	if intent.wants_jump:
		_until_jump = JUMP_EVERY
	return intent
