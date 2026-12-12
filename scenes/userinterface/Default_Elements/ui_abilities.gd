@tool
extends Control
@export var img: Texture2D
@export var cost: int = 1
@onready var img_container: TextureRect = $Ability
@onready var pip: TextureRect = $ap_cost/ap_pip
@onready var pip_holder: HBoxContainer = $ap_cost
@onready var selected_indicator: CanvasItem = $Selected

var selected: bool = true: 
	set(value):
		selected = value
		if is_node_ready():
			selected_indicator.visible = selected

func _ready() -> void:
	pip.visible = false
	selected_indicator.visible = selected
	_set_icon(img)
func _process(delta: float) -> void:
	_build_ap_cost(cost)
	
func _build_ap_cost(c: int) -> void:
	for child in pip_holder.get_children():
		if child != pip:
			child.queue_free()
	for i in range(c):
		var p: TextureRect = pip.duplicate()
		p.visible = true
		pip_holder.add_child(p)

func _set_icon(img: CompressedTexture2D) ->void:
	img = img
	if is_node_ready():
		_apply_img(img)
func _apply_img(p: CompressedTexture2D) -> void:
	img_container.texture = p 
