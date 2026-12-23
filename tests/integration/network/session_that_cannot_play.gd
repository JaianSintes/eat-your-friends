class_name SessionThatCannotPlay
extends "res://autoloads/net_session.gd"
## As in a release without Steam: there is no transport.


func can_play() -> bool:
	return false
