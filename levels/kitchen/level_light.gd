@tool
class_name LevelLight
extends LightmapGI
## The light of the level, calculated beforehand (TECH_SPEC §11.2). `tools/bake_light.py` does it,
## and a test fails if the level changes and nobody does it again.

## What the level was like.
@export var baked_from: String


## Changes with everything that changes the light: the pieces, where they are, the lamps, and how it
## is calculated.
func fingerprint() -> String:
	var level: Node = get_parent()
	var lines: PackedStringArray = [_options()]
	for node: Node in level.find_children("*", "Node3D", true, false):
		var thing: Node3D = node
		var line: String = ""
		if thing is LevelBlock:
			var block: LevelBlock = thing
			line = "%s %d" % [_numbers([block.size]), block.quarters]
			line += _file_of(block.material)
			if block.material is ShaderMaterial:
				line += _file_of((block.material as ShaderMaterial).shader)
			for model: PackedScene in block.models:
				line += _file_of(model)
		elif thing is Light3D:
			var light: Light3D = thing
			line = "%s %s" % [light.light_color.to_html(), light.light_bake_mode]
			line += " %.3f %s" % [light.light_energy, light.shadow_enabled]
			if light is OmniLight3D:
				var lamp: OmniLight3D = light
				line += " %.3f %.3f" % [lamp.omni_range, lamp.omni_attenuation]
		elif thing.scene_file_path.ends_with(".glb"):
			line = _file_of(load(thing.scene_file_path))
		else:
			continue
		var place: Transform3D = thing.global_transform
		var basis_of_it: Basis = place.basis
		line += _numbers([basis_of_it.x, basis_of_it.y, basis_of_it.z, place.origin])
		lines.append("%s %s" % [level.get_path_to(thing), line])
	return "\n".join(lines).md5_text()


func _options() -> String:
	var line: String = "%d %d %.3f" % [quality, bounces, bounce_indirect_energy]
	line += " %.3f %d %d" % [texel_scale, max_texture_size, environment_mode]
	return line + " %s %s %s %.4f" % [directional, interior, use_denoiser, bias]


func _file_of(resource: Resource) -> String:
	if resource == null:
		return ""
	var path: String = resource.resource_path
	if path.ends_with(".glb"):
		return " %s" % FileAccess.get_md5(path)
	return " %s" % _read(path).md5_text()


## With what it includes, if it is a shader.
func _read(path: String) -> String:
	# A text file may have other line endings in another computer.
	var text: String = FileAccess.get_file_as_string(path).replace("\r", "")
	for line: String in text.split("\n"):
		if line.begins_with("#include "):
			text += _read(line.get_slice('"', 1))
	return text


func _numbers(vectors: Array[Vector3]) -> String:
	var text: String = ""
	for vector: Vector3 in vectors:
		for axis: int in 3:
			# Adding 0.0 makes that -0.0 is 0.0.
			text += " %.2f" % (snappedf(vector[axis], 0.01) + 0.0)
	return text
