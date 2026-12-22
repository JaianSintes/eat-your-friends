class_name LocalLaunch
extends RefCounted
## Command line of the local instances: --local=host or --local=join, and --local-port=N.

const ROLE: String = "--local="
const PORT: String = "--local-port="
const HOST: String = "host"
const JOIN: String = "join"

## HOST, JOIN or empty if the instance does not start a session on its own.
var role: String = ""
var port: int = LocalTransport.DEFAULT_PORT


static func parse(arguments: PackedStringArray) -> LocalLaunch:
	var launch: LocalLaunch = LocalLaunch.new()
	for argument: String in arguments:
		var value: String = argument.get_slice("=", 1)
		if argument.begins_with(ROLE) and value in [HOST, JOIN]:
			launch.role = value
		elif argument.begins_with(PORT) and value.is_valid_int():
			launch.port = value.to_int()
	return launch
