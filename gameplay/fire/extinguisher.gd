class_name Extinguisher
extends Node3D
## What is seen of the extinguisher (GDD §7.7), full or empty, and the foam that comes out of it.
## It is the look of its object: ExtinguisherLink says how it is.

## Seconds of foam against an ingredient.
const BURST: float = 0.5

var is_empty: bool = false

var _burst_left: float = 0.0

@onready var _full_mark: Node3D = $Full
@onready var _empty_mark: Node3D = $Empty
@onready var _foam: GPUParticles3D = $Foam


func _ready() -> void:
	fill()
	set_process(false)


func _process(delta: float) -> void:
	_burst_left -= delta
	if _burst_left <= 0.0:
		stop_foam()


## The one of that object, or null.
static func of(item: Item) -> Extinguisher:
	var found: Array[Node] = item.find_children("*", "Extinguisher", true, false)
	return null if found.is_empty() else found[0]


func fill() -> void:
	is_empty = false
	_show_marks()


## Everything comes out at once.
func burst() -> void:
	is_empty = true
	_show_marks()
	start_foam()
	_burst_left = BURST
	set_process(true)


func start_foam() -> void:
	set_process(false)
	_foam.emitting = true


func stop_foam() -> void:
	set_process(false)
	_foam.emitting = false


## Green or red, as in the real ones.
func _show_marks() -> void:
	_full_mark.visible = not is_empty
	_empty_mark.visible = is_empty
