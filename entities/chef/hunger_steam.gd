class_name HungerSteam
extends GPUParticles3D
## The steam that comes out of the head of the chef: the hungrier it is, the more there is (GDD
## §5.4). It is part of its look, so who sees with its eyes does not have it in front.

const SHADER: Shader = preload("res://assets/shaders/steam_puff.gdshader")
## Puffs in the air in the last phase, and the part of them that there is in each phase.
const PUFFS: int = 48
const SHARES: Array[float] = [0.12, 0.45, 1.0]
## Of each phase: metres of the biggest puffs, and metres per second when they come out.
const SIZES: Array[float] = [0.3, 0.45, 0.6]
const SPEEDS: Array[float] = [0.5, 0.9, 1.5]
## Seconds that a puff lasts.
const LIFE: float = 1.4
## Metres over the eyes, and around the head.
const HEIGHT: float = 0.2
const SPREAD: float = 0.22
const COLOR: Color = Color(1.0, 1.0, 1.0, 0.6)
## Part of the speed of the chef that the puffs keep: running, they stay behind as in a train.
const DRAG: float = 0.6

## The eyes of the chef: it crouches, and the steam goes down with it.
var head: Node3D

var _moves: ParticleProcessMaterial = ParticleProcessMaterial.new()


func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	amount = PUFFS
	lifetime = LIFE
	local_coords = false
	# Of the place where it was one second ago too.
	visibility_aabb = AABB(Vector3(-10.0, -3.0, -10.0), Vector3(20.0, 8.0, 20.0))
	_moves.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	_moves.emission_sphere_radius = SPREAD
	_moves.direction = Vector3.UP
	_moves.spread = 25.0
	_moves.inherit_velocity_ratio = DRAG
	_moves.gravity = Vector3.UP * 0.4
	_moves.scale_curve = _create_growth()
	_moves.color_ramp = _create_fading()
	process_material = _moves
	var puff: ShaderMaterial = ShaderMaterial.new()
	puff.shader = SHADER
	var quad: QuadMesh = QuadMesh.new()
	quad.material = puff
	draw_pass_1 = quad
	show_phase(0)


func _process(_delta: float) -> void:
	if head != null:
		position.y = head.position.y + HEIGHT


## From 0, as in `HungerRules.PHASES`.
func show_phase(phase: int) -> void:
	amount_ratio = SHARES[phase]
	_moves.scale_min = SIZES[phase] * 0.6
	_moves.scale_max = SIZES[phase]
	_moves.initial_velocity_min = SPEEDS[phase] * 0.7
	_moves.initial_velocity_max = SPEEDS[phase]


func _create_growth() -> CurveTexture:
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.3))
	curve.add_point(Vector2(1.0, 1.0))
	var texture: CurveTexture = CurveTexture.new()
	texture.curve = curve
	return texture


func _create_fading() -> GradientTexture1D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = [0.0, 0.15, 1.0]
	gradient.colors = [Color(COLOR, 0.0), COLOR, Color(COLOR, 0.0)]
	var texture: GradientTexture1D = GradientTexture1D.new()
	texture.gradient = gradient
	return texture
