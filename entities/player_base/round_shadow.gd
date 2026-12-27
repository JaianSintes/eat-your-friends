class_name RoundShadow
extends Decal
## The shadow of a character: the light of the kitchen is calculated beforehand and does not know
## where they are (TECH_SPEC §11.2). It falls on what is under the feet, and not on characters.

## Layers of the meshes: what gets the shadow and what does not.
const CHARACTERS: int = 2
## Wider than the body.
const SPREAD: float = 1.35
## Metres under the feet where it still reaches, and over them, for the steps and the ramps.
const DEPTH: float = 1.4
const STEP: float = 0.15


func fit(body_radius: float) -> void:
	var width: float = body_radius * SPREAD * 2.0
	size = Vector3(width, DEPTH + STEP, width)
	position.y = (STEP - DEPTH) * 0.5
