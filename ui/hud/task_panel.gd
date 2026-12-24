class_name TaskPanel
extends PanelContainer
## The four tasks and which ones are completed, while its key is held. Both roles can see it
## (GDD §8.2).

const ACTION: StringName = &"task_panel"
const DONE_COLOR: Color = Color(0.45, 0.9, 0.45)

@onready var _rows: GridContainer = %Rows


func _ready() -> void:
	hide()
	# It can change while it is open.
	NetSession.tasks.completed.connect(_show_tasks.unbind(2))


func _process(_delta: float) -> void:
	var is_held: bool = Input.is_action_pressed(ACTION)
	if is_held and not visible:
		_show_tasks()
	visible = is_held


## The local player is out of the match (GDD §8.5), or the match is over.
func stop() -> void:
	hide()
	set_process(false)


func _show_tasks() -> void:
	for cell: Node in _rows.get_children():
		_rows.remove_child(cell)
		cell.queue_free()
	for task: StringName in TaskBoard.ALL:
		var is_done: bool = NetSession.tasks.board.is_completed(task)
		_add_cell("TASK_%s" % String(task).to_upper(), is_done)
		_add_cell("UI_HUD_TASK_DONE" if is_done else "UI_HUD_TASK_PENDING", is_done)


func _add_cell(key: String, is_done: bool) -> void:
	var label: Label = Label.new()
	label.text = key
	label.modulate = DONE_COLOR if is_done else Color.WHITE
	_rows.add_child(label)
