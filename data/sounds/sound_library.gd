class_name SoundLibrary
extends Resource
## The sounds that the author has chosen, by their name (B4-D21).

const PATH: String = "res://data/sounds/sounds.tres"
const STEP: StringName = &"step"
const CHEF_STEP: StringName = &"chef_step"
const JUMP: StringName = &"jump"
const LAND: StringName = &"land"
const SCARE: StringName = &"scare"
const GRABBED: StringName = &"grabbed"
const MARINATE: StringName = &"marinate"
const RESCUED: StringName = &"rescued"
const DISH_READY: StringName = &"dish_ready"
const EAT: StringName = &"eat"
const STUNNED: StringName = &"stunned"
const CHEF_GRAB: StringName = &"chef_grab"
const CHEF_LAUGH: StringName = &"chef_laugh"
const CHEF_INHALE: StringName = &"chef_inhale"
## Followed by the phase of the hunger that starts.
const CHEF_ROAR: String = "chef_roar_%s"
## Followed by the ability.
const ABILITY: String = "ability_%s"
const CAMOUFLAGE_END: StringName = &"camouflage_end"
const ABILITY_FAILED: StringName = &"ability_failed"
const FUSE_TAKE: StringName = &"fuse_take"
const ITEM_LAND_SMALL: StringName = &"item_land_small"
const ITEM_LAND_LOUD: StringName = &"item_land_loud"
const PLATE_BREAK: StringName = &"plate_break"
const FIRE_ALARM: StringName = &"fire_alarm"
const EXTINGUISHER: StringName = &"extinguisher"
const MAIN_PANEL: StringName = &"main_panel"
const MISSION_DELIVERED: StringName = &"mission_delivered"
const SAW: StringName = &"saw"
const LEVER: StringName = &"lever"
const HATCH: StringName = &"hatch"
const SWITCH: StringName = &"switch"
const DRAWER: StringName = &"drawer"
const TRAP_SNAP: StringName = &"trap_snap"
const SET_FREE: StringName = &"set_free"
const SWITCH_RESET: StringName = &"switch_reset"
const TASK_DONE: StringName = &"task_done"
const EXIT_ALARM: StringName = &"exit_alarm"
const EXIT_CLOSED: StringName = &"exit_closed"
const LAST_SURVIVOR: StringName = &"last_survivor"
const REVEALED: StringName = &"revealed"
const VICTORY: StringName = &"victory"
const DEFEAT: StringName = &"defeat"
const UI_HOVER: StringName = &"ui_hover"
const UI_ACCEPT: StringName = &"ui_accept"
const UI_CANCEL: StringName = &"ui_cancel"
const UI_ERROR: StringName = &"ui_error"

@export var streams: Dictionary[StringName, AudioStream] = {}
## Without a sound on purpose: the author wants them like this (B4-D37), or has not been offered
## any yet (B4-D43).
@export var silent: Array[StringName] = []
## The base of the music of the match.
@export var music: AudioStream


## Null if it is silent. Who plays sounds knows it.
func find(id: StringName) -> AudioStream:
	return streams.get(id)
