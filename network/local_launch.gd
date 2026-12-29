class_name LocalLaunch
extends RefCounted
## Command line of the local instances: --local=host or --local=join, --local-port=N and, only
## for the host, --local-start=N, which starts the match when there are N players,
## --local-no-chef, which makes everybody an ingredient, --local-seed=N, which always draws the
## same places for the tasks, and --local-size=N, the size of the ingredients, in percent.

const ROLE: String = "--local="
const PORT: String = "--local-port="
const START: String = "--local-start="
const NO_CHEF: String = "--local-no-chef"
const SEED: String = "--local-seed="
const SIZE: String = "--local-size="
const HOST: String = "host"
const JOIN: String = "join"

## HOST, JOIN or empty if the instance does not start a session on its own.
var role: String = ""
var port: int = LocalTransport.DEFAULT_PORT
## 0 if the match does not start on its own.
var start_at: int = 0
var has_chef: bool = true
## 0 if each match draws its own.
var task_seed: int = 0
## 0 is the one of the balance.
var ingredient_size: int = 0


static func parse(arguments: PackedStringArray) -> LocalLaunch:
	var launch: LocalLaunch = LocalLaunch.new()
	for argument: String in arguments:
		var value: String = argument.get_slice("=", 1)
		if argument.begins_with(ROLE) and value in [HOST, JOIN]:
			launch.role = value
		elif argument.begins_with(PORT) and value.is_valid_int():
			launch.port = value.to_int()
		elif argument.begins_with(START) and value.is_valid_int():
			launch.start_at = value.to_int()
		elif argument.begins_with(SEED) and value.is_valid_int():
			launch.task_seed = value.to_int()
		elif argument.begins_with(SIZE) and value.is_valid_int():
			launch.ingredient_size = value.to_int()
		elif argument == NO_CHEF:
			launch.has_chef = false
	return launch
