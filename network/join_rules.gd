class_name JoinRules
extends RefCounted
## Who can join a session and when the match can start (GDD §2.2, TECH_SPEC §7.2).

const MIN_PLAYERS: int = 4
const MAX_NAME_LENGTH: int = 32
const SESSION_FULL: StringName = &"session_full"
const VERSION_MISMATCH: StringName = &"version_mismatch"
const MATCH_IN_PROGRESS: StringName = &"match_in_progress"


## Why somebody cannot join, or empty if nothing prevents it. The version goes first: who has
## another build must know it even when there is no room.
static func find_rejection(
	version: String, own_version: String, is_locked: bool, is_full: bool
) -> StringName:
	if version != own_version:
		return VERSION_MISMATCH
	if is_locked:
		return MATCH_IN_PROGRESS
	return SESSION_FULL if is_full else &""


## With enough players all of them have to be ready. A small match is only for development, and
## nobody waits in it.
static func can_start(players: int, are_ready: bool, allows_small_matches: bool) -> bool:
	return are_ready if players >= MIN_PLAYERS else allows_small_matches and players > 0


## The name comes from another machine: without control characters and not too long.
static func clean_name(text: String) -> String:
	return text.strip_escapes().strip_edges().left(MAX_NAME_LENGTH)
