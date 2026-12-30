class_name PrizeLink
extends Node
## Service of the prizes of the veteran (GDD §7.10). Who delivers its third mission gets one that
## nobody has had, and any ingredient can use it. The host decides and tells everybody.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## In every machine: that player has that prize now.
signal given(player_id: int, prize: StringName)

const FILM: StringName = &"cling_film"
const PRESERVATIVE: StringName = &"preservative"
const BUTTER: StringName = &"butter_bar"
const HAM_KNIFE: StringName = &"ham_knife"
const PRIZES: Array[StringName] = [FILM, PRESERVATIVE, BUTTER, HAM_KNIFE]
const NOBODY: int = 0

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var items: ItemLink
var capture: CaptureLink
var stuns: StunLink

## What every machine knows. Seconds left of who is invisible, and of who has just slipped.
var film_left: Dictionary[int, float] = {}
var slippery_left: Dictionary[int, float] = {}
## Who has butter on, and how many more captures each one stands.
var buttered: Array[int] = []
var extra_captures: Dictionary[int, int] = {}
## Seconds until the ham knife can be used again.
var ham_left: float = 0.0

## Gives the PlayerBase of a player, or null.
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null
## Only on the host: the ones that nobody has had, in the order in which they are given.
var _waiting: Array[StringName] = []
var _seed: int = 0


func _ready() -> void:
	set_process(false)
	EventBus.mission_delivered.connect(_on_mission_delivered)
	EventBus.ingredient_grabbed.connect(_on_grabbed)


func _process(delta: float) -> void:
	ham_left = maxf(ham_left - delta, 0.0)
	for player_id: int in slippery_left.keys():
		slippery_left[player_id] -= delta
		if slippery_left[player_id] <= 0.0:
			slippery_left.erase(player_id)
	for player_id: int in film_left.keys():
		film_left[player_id] -= delta
		if film_left[player_id] <= 0.0:
			_unwrap(player_id)


## For ItemLink: they are objects like the others, but they are nowhere until somebody gets them.
static func spots() -> Array[ItemSpot]:
	var found: Array[ItemSpot] = []
	for prize: StringName in PRIZES + [HatchLink.MAP]:
		found.append(ItemSpot.new(prize, Transform3D.IDENTITY))
	return found


## A match starts to load: the host has drawn that number.
func prepare(random_seed: int) -> void:
	_seed = random_seed


## After ItemLink and CaptureLink.
func begin(find_player: Callable) -> void:
	finish()
	_find_player = find_player
	for prize: StringName in PRIZES + [HatchLink.MAP]:
		items.board.use_up_all(prize)
	set_process(true)
	if not multiplayer.is_server():
		return
	capture.rules.butter.slipped.connect(_on_slipped)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = _seed
	var left: Array[StringName] = PRIZES.duplicate()
	while not left.is_empty():
		_waiting.append(left.pop_at(random.randi_range(0, left.size() - 1)))


func finish() -> void:
	film_left.clear()
	slippery_left.clear()
	buttered.clear()
	extra_captures.clear()
	ham_left = 0.0
	_waiting.clear()
	# The players go away with their match, and this keeps hearing the events.
	_find_player = func(_player_id: int) -> PlayerBase: return null
	set_process(false)


func forget(player_id: int) -> void:
	film_left.erase(player_id)


## Only on the host, like the other uses: true if it is spent.
func wrap(player: PlayerBase, _item: StringName, _look: Vector3) -> bool:
	_tell(notify_wrapped, player.player_id)
	return true


func preserve(player: PlayerBase, _item: StringName, _look: Vector3) -> bool:
	capture.rules.limits[player.player_id] += 1
	_tell(notify_preserved, player.player_id)
	return true


## On the companion that it has in front, or on itself.
func spread(player: PlayerBase, _item: StringName, look: Vector3) -> bool:
	var margin: float = GameConfig.balance.grab_latency_margin
	var yaw: float = atan2(-look.x, -look.z)
	var target_id: int = _find_target(player, player.sync.latest_place(), yaw, margin)
	if not capture.rules.butter.spread_on(target_id):
		return false
	_tell(notify_buttered, target_id)
	return true


## It is never spent: it has to wait.
func slash(player: PlayerBase, _item: StringName, look: Vector3) -> bool:
	if ham_left <= 0.0 and stuns.attack(player, look, GameConfig.balance.ham_knife_stun):
		_tell(notify_slashed, player.player_id)
	return false


## What the key of the local player does now with each one.
func hint_of_film(player: PlayerBase) -> StringName:
	return &"" if film_left.has(player.player_id) else &"UI_HUD_WRAP"


func hint_of_preservative(_player: PlayerBase) -> StringName:
	return &"UI_HUD_PRESERVE"


func hint_of_butter(player: PlayerBase) -> StringName:
	var target_id: int = _find_target(player, player.global_position, player.input.yaw)
	if buttered.has(target_id):
		return &"UI_HUD_CANNOT_SPREAD"
	return &"UI_HUD_SPREAD" if target_id == player.player_id else &"UI_HUD_SPREAD_ON_FRIEND"


func hint_of_ham_knife(player: PlayerBase) -> StringName:
	return stuns.hint(player) if ham_left <= 0.0 else &""


## At its feet if it has no room for it.
@rpc("authority", "call_local", "reliable")
func notify_prize_given(player_id: int, prize: StringName, place: Vector3) -> void:
	for index: int in items.board.items().size():
		if items.board.items()[index].id == prize and place.is_finite():
			items.board.put_back(index + 1, place)
			items.board.give(index + 1, player_id)
			given.emit(player_id, prize)


@rpc("authority", "call_local", "reliable")
func notify_wrapped(player_id: int) -> void:
	var body: PlayerBase = _find_player.call(player_id)
	if is_processing() and body != null:
		film_left[player_id] = GameConfig.balance.cling_film_duration
		# It still sees its own hands.
		_show(body, body.is_local)


@rpc("authority", "call_local", "reliable")
func notify_preserved(player_id: int) -> void:
	extra_captures[player_id] = extra_captures.get(player_id, 0) + 1


@rpc("authority", "call_local", "reliable")
func notify_buttered(player_id: int) -> void:
	buttered.append(player_id)


@rpc("authority", "call_local", "reliable")
func notify_slipped(player_id: int) -> void:
	buttered.erase(player_id)
	slippery_left[player_id] = GameConfig.balance.butter_grace_time


@rpc("authority", "call_local", "reliable")
func notify_slashed(_player_id: int) -> void:
	ham_left = GameConfig.balance.ham_knife_cooldown


## The last captures that it stands are the ones of the preservative.
func _on_grabbed(player_id: int, captures: int) -> void:
	_unwrap(player_id)
	var body: PlayerBase = _find_player.call(player_id)
	if body != null and captures >= body.data.captures_to_eliminate:
		extra_captures.erase(player_id)


## Its time is over, or the chef has it.
func _unwrap(player_id: int) -> void:
	if not film_left.erase(player_id):
		return
	var body: PlayerBase = _find_player.call(player_id)
	if body != null:
		_show(body, true)


## What it is disguised as is always seen.
func _show(body: PlayerBase, is_visible: bool) -> void:
	body.is_invisible = not is_visible
	body.visual.set_shown(is_visible and not body.is_disguised)


func _find_target(player: PlayerBase, from: Vector3, yaw: float, margin: float = 0.0) -> int:
	var ids: Array[int] = []
	var centres: Array[Vector3] = []
	for player_id: int in capture.players_in(CaptureRules.Status.FREE):
		var body: PlayerBase = _find_player.call(player_id)
		if body != null and body != player and not body.captivity.is_sheltered:
			ids.append(player_id)
			centres.append(body.centre())
	var world: World3D = player.get_world_3d()
	var index: int = GrabRules.find_most_centred(world, from, yaw, centres, margin)
	return player.player_id if index < 0 else ids[index]


## Every machine hears it, but only the host has prizes.
func _on_mission_delivered(player_id: int, count: int, team_count: int) -> void:
	if not multiplayer.is_server() or not is_processing():
		return
	var balance: BalanceConfig = GameConfig.balance
	if count == balance.missions_per_ingredient and not _waiting.is_empty():
		var prize: StringName = _waiting.pop_front()
		_give(player_id, prize)
	if team_count == balance.missions_for_map:
		_give(player_id, HatchLink.MAP)


func _give(player_id: int, prize: StringName) -> void:
	var body: PlayerBase = _find_player.call(player_id)
	print("[prizes] %d gets %s" % [player_id, prize])
	for id: int in _everybody():
		notify_prize_given.rpc_id(id, player_id, prize, body.sync.latest_place())


func _on_slipped(player_id: int) -> void:
	print("[prizes] %d slips out of the hands of the chef" % player_id)
	_tell(notify_slipped, player_id)


func _tell(message: Callable, player_id: int) -> void:
	for id: int in _everybody():
		message.rpc_id(id, player_id)


func _everybody() -> PackedInt32Array:
	return get_players.call()
