class_name SquatPose
extends Resource
## How a character looks when it crouches (GDD §10.2): almost on the floor, with its proportions.
## In degrees and metres of its model, as tall as it is when it stands.

## Bones that lean, and how much: forward if it is positive. The ones that hang from another
## one come after it.
@export var leans: Dictionary[StringName, float] = {}
## Bones that move, and how much, before they lean.
@export var moves: Dictionary[StringName, Vector3] = {}
## Bones that fold, and what is left of their height: only for what is soft, as the leaves.
@export var folds: Dictionary[StringName, float] = {}

@export_group("Right side")
## Of the ankle, from the feet of the body.
@export var foot: Vector3
## Where the knee points.
@export var knee: Vector3
## Degrees that the foot turns out.
@export var foot_turn: float
## If it rests on its hands. If not, its animation moves them.
@export var has_hands_down: bool
## Of the wrist, from the feet of the body.
@export var hand: Vector3
@export var elbow: Vector3
## Where the fingers point.
@export var fingers: Vector3
