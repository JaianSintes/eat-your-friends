class_name TestProjectSettings
extends GdUnitTestSuite
## Guards the engine settings that the approved decisions depend on.


func test_engine_is_the_approved_version() -> void:
	var version: Dictionary = Engine.get_version_info()
	assert_int(version["major"]).is_equal(4)
	assert_int(version["minor"]).is_equal(7)


func test_physics_engine_is_jolt() -> void:
	var physics_engine: String = ProjectSettings.get_setting("physics/3d/physics_engine")
	assert_str(physics_engine).is_equal("Jolt Physics")


func test_renderer_is_forward_plus() -> void:
	var renderer: String = ProjectSettings.get_setting("rendering/renderer/rendering_method")
	assert_str(renderer).is_equal("forward_plus")


func test_untyped_declarations_are_errors() -> void:
	var level: int = ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration")
	assert_int(level).is_equal(2)
