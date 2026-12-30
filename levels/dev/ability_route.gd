class_name AbilityRoute
extends MatchRoute
## Development: the same match as MatchRoute, where everybody uses its ability too. The steak
## dashes through the potato, the mushroom hides, the chef smells the four of them, the potato
## rolls, and the carrot looks for who marinates.
## --local-abilities turns it on, only in debug builds, for five players. It decides nothing: it
## is not a bot. tools/instances.py reads what it prints.

const ABILITIES_ARGUMENT: String = "--local-abilities"
## In a line with the potato, with room to dash.
const DASH_FROM: Vector2 = Vector2(23.0, 4.0)
## Far, in a line without furniture.
const ROLL_TOWARDS: Vector2 = Vector2(24.5, 4.0)
## Where the others wait: the direction does not matter for the abilities that move nobody.
const MIDDLE: Vector2 = Vector2(21.0, 6.0)
## Beats of the uses before the first capture, and the one of the vision, after it.
const DASHED: int = 1
const HIDDEN: int = 2
const SMELT: int = 3
const ROLLED: int = 4
const PLACED: int = 6
const SEEN: int = 7

## The dash or the roll of this player goes on: the next step waits, or it would start from the
## place where it was used.
var _is_moving: bool = false


## Null if the command line does not ask for it.
static func create_if_requested() -> MatchRoute:
	var is_asked: bool = OS.is_debug_build() and OS.get_cmdline_user_args().has(ABILITIES_ARGUMENT)
	return AbilityRoute.new() if is_asked else null


func _ready() -> void:
	super()
	var character: StringName = GameConfig.characters.find_key(_body.data)
	_steps = ability_steps_of(character)
	EventBus.ability_activated.connect(_on_ability_activated)
	EventBus.ability_ended.connect(_on_ability_ended)
	EventBus.smell_started.connect(func() -> void: _note("smells", []))
	EventBus.smell_revealed.connect(_on_smell_revealed)


func read(delta: float) -> PlayerIntent:
	return PlayerIntent.new() if _is_moving else super(delta)


## The steps of the match come later, by the beats of the abilities.
static func ability_steps_of(character: StringName) -> Array[MatchStep]:
	var steps: Array[MatchStep] = []
	var is_using: bool = false
	for step: MatchStep in steps_of(character):
		if step.action != MatchStep.Action.WALK:
			# The carrot first waits for who marinates.
			if not is_using and character != &"carrot":
				steps.append_array(_uses_of(character))
			var beats: int = ROLLED + (1 if step.until > PLACED - ROLLED else 0)
			# Only the chef has one more: what it finds.
			step.until += beats + (1 if character == GameConfig.CHEF else 0)
			steps.append(step)
			if not is_using and character == &"carrot":
				steps.append_array(_uses_of(character))
			is_using = true
		else:
			steps.append(step)
	if not is_using:
		steps.append_array(_uses_of(character))
	return steps


static func _uses_of(character: StringName) -> Array[MatchStep]:
	var steps: Array[MatchStep] = []
	match character:
		GameConfig.CHEF:
			# It waits until it has found them.
			steps.assign([_wait(HIDDEN), _use(SMELT), _wait(ROLLED + 1)])
		&"steak":
			steps = _walk([DASH_FROM])
			steps.append(_use(DASHED, POTATO))
			steps.append_array(_walk([STEAK]))
		&"mushroom":
			steps.assign([_wait(DASHED), _use(HIDDEN)])
		&"potato":
			# The chef takes long to arrive: the dash has already pushed it.
			steps.append(_wait(SMELT))
			steps.append_array(_walk([POTATO]))
			steps.append(_use(ROLLED, ROLL_TOWARDS))
			steps.append_array(_walk([POTATO]))
		&"carrot":
			steps.append(_use(SEEN))
	return steps


static func _wait(until: int) -> MatchStep:
	return MatchStep.new(MatchStep.Action.WAIT, until)


static func _use(until: int, towards: Vector2 = MIDDLE) -> MatchStep:
	return MatchStep.new(MatchStep.Action.USE, until, _floor(towards))


func _press_for(step: MatchStep) -> PlayerIntent:
	if step.action != MatchStep.Action.USE:
		return super(step)
	var intent: PlayerIntent = PlayerIntent.new()
	_look_at(step.place)
	# The mushroom has to hold it until it is an object.
	intent.holds_ability = true
	if _until_press <= 0.0:
		_until_press = PRESS_EVERY
		# Each one hears only one of the two.
		intent.wants_ability = true
		intent.wants_smell = true
	return intent


func _on_ability_activated(player_id: int, ability: StringName) -> void:
	_note("used", [ability, player_id])
	if player_id == _body.player_id:
		_is_moving = ability in [&"dash", &"roll"]


func _on_ability_ended(player_id: int, _ability: StringName) -> void:
	if player_id == _body.player_id:
		_is_moving = false


## Only the machine of the chef has to hear it. The tool checks whose it is.
func _on_smell_revealed(player_ids: PackedInt32Array) -> void:
	beat += 1
	var character: StringName = GameConfig.characters.find_key(_body.data)
	print("SMELL_FOUND %s %d" % [character, player_ids.size()])
