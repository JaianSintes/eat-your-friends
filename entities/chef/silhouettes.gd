class_name Silhouettes
extends Node3D
## What the chef sees when it gets the positions of the ingredients (GDD §8.2): a silhouette in
## each place, also behind the walls. They do not move: they are where the ingredients were.

const COLOR: Color = Color(1.0, 0.35, 0.2, 0.75)

var _material: StandardMaterial3D = StandardMaterial3D.new()
var _mesh: CapsuleMesh = CapsuleMesh.new()
var _left: float = 0.0


func _ready() -> void:
	# The places are the ones of the level: they do not follow the chef.
	top_level = true
	_material.albedo_color = COLOR
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.no_depth_test = true
	# Also through the smoke of a fire.
	_material.disable_fog = true
	var data: CharacterData = GameConfig.characters[GameConfig.INGREDIENT]
	_mesh.radius = data.body_radius
	_mesh.height = data.body_height
	_mesh.material = _material
	# It only arrives in the machine of the chef.
	EventBus.ingredients_revealed.connect(
		func(places: PackedVector3Array) -> void:
			show_at(places, GameConfig.balance.reveal_silhouette_duration)
	)


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		_clear()


func show_at(places: PackedVector3Array, seconds: float) -> void:
	_clear()
	_left = seconds
	global_transform = Transform3D.IDENTITY
	for place: Vector3 in places:
		var body: MeshInstance3D = MeshInstance3D.new()
		body.mesh = _mesh
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.position = place + Vector3.UP * _mesh.height * 0.5
		add_child(body)


func _clear() -> void:
	for body: Node in get_children():
		body.queue_free()
		remove_child(body)
