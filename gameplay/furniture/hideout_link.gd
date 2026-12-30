class_name HideoutLink
extends Node
## Service of the furniture that opens (GDD §7.5): a player uses a piece, like any other object,
## and the host decides whether it opens, closes, or hides that player.
##
## It lives with the session: a message that arrives out of a match is ignored without errors.

const NOBODY: int = 0
const JAMMED: String = "INTERACT_HIDEOUT_JAMMED"
const PROMPTS: Dictionary[HideoutRules.Act, String] = {
	HideoutRules.Act.OPEN: "INTERACT_HIDEOUT_OPEN",
	HideoutRules.Act.CLOSE: "INTERACT_HIDEOUT_CLOSE",
	HideoutRules.Act.ENTER: "INTERACT_HIDEOUT_ENTER",
}

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## Only on the host, and only during a match.
var rules: HideoutRules

## Empty out of a match.
var _hideouts: Array[Hideout] = []
## Gives the PlayerBase of a player, or null.
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null


func _ready() -> void:
	# Every machine hears them, so there is no message to say that the piece is empty.
	EventBus.ingredient_grabbed.connect(forget.unbind(1))
	EventBus.ingredient_eliminated.connect(forget.unbind(1))


## The players are in the level.
func begin(level: Node, find_player: Callable, player_ids: Array[int]) -> void:
	finish()
	_find_player = find_player
	_hideouts = Hideout.find_all(level)
	for index: int in _hideouts.size():
		var hideout: Hideout = _hideouts[index]
		hideout.interactable.can_use = _can_use.bind(hideout)
		hideout.interactable.used.connect(_on_used.bind(index))
		hideout.jammed.connect(_show_way_out.bind(hideout))
		_show_prompt(hideout)
	for player_id: int in player_ids:
		var body: PlayerBase = find_player.call(player_id)
		if body == null or body is Chef:
			continue
		body.captivity.leave_pressed.connect(leave)
		body.view.switched.connect(_show_insides.unbind(1))
		for hideout: Hideout in _hideouts:
			hideout.let_through(body)
	if multiplayer.is_server():
		rules = HideoutRules.new(_hideouts.size())


## In every machine: the open doors do not stop the chef while it looks like an ingredient.
func let_through(chef: Chef, value: bool) -> void:
	for hideout: Hideout in _hideouts:
		hideout.let_through(chef, value)


## The furniture stays as it is, behind the results.
func finish() -> void:
	for hideout: Hideout in _hideouts:
		if is_instance_valid(hideout):
			hideout.interactable.used.disconnect(_on_used)
			hideout.jammed.disconnect(_show_way_out)
	_hideouts.clear()
	rules = null


## Somebody has taken that player out of its hiding place, or it is out of the match.
func forget(player_id: int) -> void:
	if rules != null:
		rules.empty(player_id)
	for hideout: Hideout in _hideouts:
		if hideout.occupant == player_id:
			_show(hideout, hideout.is_open, NOBODY)


## The local player comes out.
func leave() -> void:
	request_leave_hideout.rpc_id(SessionLink.HOST_ID)


@rpc("any_peer", "call_local", "reliable")
func request_leave_hideout() -> void:
	if not multiplayer.is_server() or rules == null:
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	for hideout: Hideout in _hideouts:
		if hideout.occupant == player_id and hideout.jam_left > 0.0:
			print("[furniture] %d cannot come out: it is stuck" % player_id)
			return
	var index: int = rules.leave(player_id)
	if index < 0:
		print("[furniture] %d is not hidden" % player_id)
		return
	_tell(index)


## `index` is its place in the order of the level.
@rpc("authority", "call_local", "reliable")
func notify_hideout(index: int, is_open: bool, occupant: int) -> void:
	if index < 0 or index >= _hideouts.size():
		return
	var hideout: Hideout = _hideouts[index]
	var was_open: bool = hideout.is_open
	_show(hideout, is_open, occupant)
	if is_open != was_open:
		EventBus.hideout_moved.emit(is_open, hideout.global_position)


func _show(hideout: Hideout, is_open: bool, occupant: int) -> void:
	var before: int = hideout.occupant
	hideout.show_state(is_open, occupant)
	var last: PlayerBase = _find_player.call(before) if before != occupant else null
	if last != null:
		last.captivity.come_out(hideout.exit_place(last.data))
	var body: PlayerBase = _find_player.call(occupant) if occupant != NOBODY else null
	if body != null:
		body.captivity.be_hidden(hideout.seat_place(), hideout.front_yaw(), not is_open)
	_show_prompt(hideout)
	_show_insides()


## Every machine hears it, but only the host has the rules.
func _on_used(player_id: int, index: int) -> void:
	var body: PlayerBase = _find_player.call(player_id)
	var hideout: Hideout = _hideouts[index]
	var is_stuck: bool = (
		Chef.is_seen_as(body) and hideout.is_open and (body as Chef).perks.has(ChefPerks.LOCKS)
	)
	hideout.jam(GameConfig.balance.lock_tart_duration if is_stuck else 0.0)
	if rules != null and body != null:
		rules.use(index, player_id, _can_enter(body, hideout))
		_tell(index)


## For who is inside.
func _show_way_out(hideout: Hideout) -> void:
	var body: PlayerBase = _find_player.call(hideout.occupant)
	if body != null and hideout.occupant != NOBODY:
		body.interactor.note = JAMMED if hideout.jam_left > 0.0 else Captivity.LEAVE_PROMPT


func _tell(index: int) -> void:
	var is_open: bool = rules.is_open(index)
	var occupant: int = rules.occupant_of(index)
	print("[furniture] %d is open: %s, inside: %d" % [index, is_open, occupant])
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_hideout.rpc_id(player_id, index, is_open, occupant)


func _can_enter(body: PlayerBase, hideout: Hideout) -> bool:
	return not body is Chef and hideout.has_room_for(body.data)


## The high ones are used from the top of something, and not by jumping from the floor.
func _can_use(player_id: int, hideout: Hideout) -> bool:
	var body: PlayerBase = _find_player.call(player_id)
	if body == null or body is Chef:
		return body != null
	if hideout.jam_left > 0.0:
		return false
	var rise: float = hideout.global_position.y - body.sync.latest_place().y
	# The host sees the others a bit late, maybe still in the air: that is only for the local one.
	if body.is_local and not body.is_on_floor():
		rise += body.data.jump_height
	return rise < body.data.jump_height + body.data.body_height


## What the key does for the player of this machine.
func _show_prompt(hideout: Hideout) -> void:
	var body: PlayerBase = _find_player.call(multiplayer.get_unique_id())
	var can_enter: bool = body != null and _can_enter(body, hideout)
	var act: HideoutRules.Act = HideoutRules.find_act(hideout.is_open, hideout.occupant, can_enter)
	hideout.interactable.prompt = PROMPTS[act]


## Who sees through the eyes of somebody that hides, also if it is out of the match.
func _show_insides() -> void:
	var seen: Hideout = null
	var eyes: float = 0.0
	for hideout: Hideout in _hideouts:
		var body: PlayerBase = null
		if hideout.occupant != NOBODY and not hideout.is_open:
			body = _find_player.call(hideout.occupant)
		if body != null and body.view.is_active():
			seen = hideout
			eyes = body.data.camera_height_crouched
		else:
			hideout.show_inside(false)
	# The last one: two pieces can be of the same furniture.
	if seen != null:
		seen.show_inside(true, eyes)
