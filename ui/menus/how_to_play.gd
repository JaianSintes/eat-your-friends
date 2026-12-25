class_name HowToPlay
extends Control
## Both cards and every ability, from the main menu (GDD §8.3).

signal closed

@onready var _ingredients: RoleCard = %Ingredients
@onready var _chef: RoleCard = %Chef
@onready var _back: Button = %Back


func _ready() -> void:
	_back.pressed.connect(closed.emit)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("menu"):
		closed.emit()


func open() -> void:
	_ingredients.show_ingredients()
	_chef.show_chef()
	show()
	_back.grab_focus()
