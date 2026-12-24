class_name MatchOutcome
extends RefCounted
## How the match ends for each player, and who wins (GDD §3.3). The victories are individual.

const ESCAPED: StringName = &"escaped"
const SURVIVED: StringName = &"survived"
const COOKED: StringName = &"cooked"
const DISCONNECTED: StringName = &"disconnected"
## The two of the chef.
const BANQUET: StringName = &"banquet"
const HUNGRY: StringName = &"hungry"
const VICTORIES: Array[StringName] = [ESCAPED, SURVIVED, BANQUET]
const ALL: Array[StringName] = [ESCAPED, SURVIVED, COOKED, DISCONNECTED, BANQUET, HUNGRY]


## `characters` has everybody who started the match, also who has left.
static func find_all(
	characters: Dictionary[int, StringName], rules: CaptureRules
) -> Dictionary[int, StringName]:
	var outcomes: Dictionary[int, StringName] = {}
	for player_id: int in characters:
		if characters[player_id] == GameConfig.CHEF:
			outcomes[player_id] = HUNGRY
		elif rules.status_of(player_id) == CaptureRules.Status.ESCAPED:
			outcomes[player_id] = ESCAPED
		elif rules.status_of(player_id) == CaptureRules.Status.SURVIVED:
			outcomes[player_id] = SURVIVED
		elif rules.reason_of(player_id) == CaptureRules.DISCONNECTED:
			outcomes[player_id] = DISCONNECTED
		else:
			outcomes[player_id] = COOKED
	# Who left before the rules existed is not in them, and it counts too.
	var has_missing: bool = outcomes.values().has(DISCONNECTED)
	if rules.chef_wins() or (has_missing and not outcomes.values().has(SURVIVED)):
		for player_id: int in characters:
			if characters[player_id] == GameConfig.CHEF:
				outcomes[player_id] = BANQUET
	return outcomes
