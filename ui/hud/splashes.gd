class_name Splashes
extends RefCounted
## What a tomato or an egg leaves on the screen of one player, for a while (GDD §7.4).

## Splashes across and down: one in each cell, anywhere inside it.
const CELLS: Vector2i = Vector2i(6, 3)
## Radius, as a part of the height of the screen.
const SMALLEST: float = 0.07
const BIGGEST: float = 0.2
const CORNERS: int = 28
## How much its edge goes in and out, as a part of its radius.
const RAGGED: float = 0.28
## Small drops around each splash.
const DROPS: int = 5
## Radius of the yolk, as a part of the one of its splash. If there are several, they are smaller.
const CORE: float = 0.48
## What it slides down until the end, for the biggest one.
const SLIDE: float = 0.12
## Seconds that it takes to go away, at the end: it gets smaller.
const LEAVING: float = 0.35

## Seconds until it goes away.
var left: float

var _item: ItemData
## Centre of each splash, as a part of the screen.
var _centres: PackedVector2Array = []
## Its outline, its drops and what is inside, as a part of the height of the screen.
var _outlines: Array[PackedVector2Array] = []
var _drops: Array[PackedVector3Array] = []
var _cores: Array[PackedVector3Array] = []


func _init(item: ItemData) -> void:
	_item = item
	left = GameConfig.balance.screen_stain_duration
	for index: int in CELLS.x * CELLS.y:
		var cell: Vector2 = Vector2(index % CELLS.x, floori(float(index) / CELLS.x))
		_add_splash((cell + Vector2(randf(), randf())) / Vector2(CELLS))


## 1 until it starts to go away, and then less until 0.
func fullness() -> float:
	return clampf(left / LEAVING, 0.0, 1.0)


func draw_on(canvas: Control) -> void:
	var gone: float = 1.0 - left / GameConfig.balance.screen_stain_duration
	var height: float = canvas.size.y
	for index: int in _centres.size():
		var weight: float = _outlines[index][0].length() / BIGGEST
		var slid: Vector2 = Vector2.DOWN * SLIDE * gone * weight * height
		var place: Vector2 = _centres[index] * canvas.size + slid
		canvas.draw_set_transform(place, 0.0, Vector2.ONE * fullness() * height)
		canvas.draw_colored_polygon(_outlines[index], _item.stain)
		for drop: Vector3 in _drops[index]:
			canvas.draw_circle(Vector2(drop.x, drop.y), drop.z, _item.stain)
		for core: Vector3 in _cores[index]:
			canvas.draw_circle(Vector2(core.x, core.y), core.z, _item.stain_core)


func _add_splash(centre: Vector2) -> void:
	var radius: float = randf_range(SMALLEST, BIGGEST)
	var turn: float = randf() * TAU
	var outline: PackedVector2Array = []
	for corner: int in CORNERS:
		var angle: float = TAU * corner / CORNERS
		# Two waves that close at the end of the turn.
		var edge: float = sin(angle * 5.0 + turn) * 0.6 + sin(angle * 3.0 - turn * 2.0) * 0.4
		outline.append(Vector2.from_angle(angle) * radius * (1.0 - RAGGED * (0.5 - edge * 0.5)))
	var drops: PackedVector3Array = []
	for _drop: int in DROPS:
		var place: Vector2 = Vector2.from_angle(randf() * TAU) * radius * randf_range(1.1, 1.6)
		drops.append(Vector3(place.x, place.y, radius * randf_range(0.05, 0.16)))
	var cores: PackedVector3Array = []
	for core: int in _item.stain_cores:
		var around: float = 0.0 if _item.stain_cores == 1 else radius * randf_range(0.2, 0.5)
		var place: Vector2 = Vector2.from_angle(turn + TAU * core / _item.stain_cores) * around
		cores.append(Vector3(place.x, place.y, radius * CORE / _item.stain_cores))
	_centres.append(centre)
	_outlines.append(outline)
	_drops.append(drops)
	_cores.append(cores)
