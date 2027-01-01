@tool
extends Control

@export var max_value: int = 10:
	set(value):
		max_value = maxi(value, 0)
		current_value = mini(current_value, max_value)
		_update_progress()
@export var current_value: int = 5:
	set(value):
		current_value = clampi(value, 0, max_value)
		_update_progress()


@onready var progress_bar: TextureProgressBar = $prog_bar


func _ready() -> void:
	_update_progress()

func _update_progress() -> void:
	if is_node_ready() and progress_bar:
		progress_bar.value = current_value
		progress_bar.max_value = max_value
