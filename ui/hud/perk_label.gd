class_name PerkLabel
extends Label
## What the chef of this machine has got from its dishes (GDD §8.2).

var _chef: Chef


func _ready() -> void:
	hide()
	set_process(false)


func _process(_delta: float) -> void:
	var lines: PackedStringArray = []
	if is_instance_valid(_chef):
		for recipe: StringName in _chef.perks.all():
			# DisguiseLabel says it, with its key.
			if recipe == ChefPerks.DISGUISE:
				continue
			lines.append(tr(RecipeData.effect_key_of(recipe)))
	text = "\n".join(lines)
	visible = not lines.is_empty()


func watch(chef: Chef) -> void:
	_chef = chef
	set_process(true)


## The match is over.
func stop() -> void:
	set_process(false)
	hide()
