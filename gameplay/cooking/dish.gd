class_name Dish
extends Node3D
## What the chef eats of a recipe (GDD §6.6): a plate with something of the colour of each one of
## its ingredients.

const PLATE: float = 0.2
const PIECE: float = 0.075
const WHITE: Color = Color(0.95, 0.94, 0.9)


static func create(recipe: StringName) -> Dish:
	var dish: Dish = Dish.new()
	var plate: CylinderMesh = CylinderMesh.new()
	plate.top_radius = PLATE
	plate.bottom_radius = PLATE * 0.6
	plate.height = 0.03
	dish._add(plate, WHITE, Vector3.ZERO)
	var ingredients: Array[StringName] = GameConfig.recipes[recipe].ingredients
	for index: int in ingredients.size():
		var piece: SphereMesh = SphereMesh.new()
		piece.radius = PIECE
		piece.height = PIECE * 1.6
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * index / ingredients.size())
		var colour: Color = GameConfig.items[ingredients[index]].colour
		dish._add(piece, colour, way * PIECE + Vector3.UP * PIECE * 0.7)
	return dish


func _add(mesh: PrimitiveMesh, colour: Color, place: Vector3) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.8
	mesh.material = material
	var shown: MeshInstance3D = MeshInstance3D.new()
	shown.mesh = mesh
	shown.position = place
	add_child(shown)
