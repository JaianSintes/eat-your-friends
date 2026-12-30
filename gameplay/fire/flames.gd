class_name Flames
extends Node3D
## The fire on a stove (GDD §7.7), with shapes of the engine until it has a model. Each flame goes
## up and down on its own, and its light with them.

## Times in a second that a flame goes up and down, the slowest and the fastest.
const SLOWEST: float = 1.3
const FASTEST: float = 2.6
## Part of its height that it loses and gains.
const RANGE: float = 0.28
const LIGHT_RANGE: float = 0.15
## Seconds to grow at the start.
const GROWTH: float = 1.5

var _elapsed: float = 0.0
var _flames: Array[MeshInstance3D] = []
var _energy: float

@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	_flames.assign($Cones.get_children())
	_energy = _light.light_energy
	_process(0.0)


func _process(delta: float) -> void:
	_elapsed += delta
	var size: float = smoothstep(0.0, GROWTH, _elapsed)
	for index: int in _flames.size():
		var speed: float = lerpf(SLOWEST, FASTEST, float(index) / _flames.size())
		var wave: float = sin((_elapsed * speed + index * 0.37) * TAU)
		_flames[index].scale = Vector3(size, size * (1.0 + RANGE * wave), size)
	var flicker: float = sin(_elapsed * TAU * FASTEST) * sin(_elapsed * TAU * SLOWEST)
	_light.light_energy = _energy * size * (1.0 + LIGHT_RANGE * flicker)
