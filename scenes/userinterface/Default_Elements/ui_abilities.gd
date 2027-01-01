@tool
extends Control

#These should be the values every bottom bar ui asset needs, comment / uncomment what you need / dont need
#Setters run update_[x] when they change.

@export var img: Texture2D:
	set(value):
		img = value
		_update_image()
@export var cost: int = 1:
	set(value):
		cost = max(0, value)
		_build_ap_cost(value)
@export var amount: int = 0:
	set(value):
		amount = max(0, value)
		_update_amount()
@export var selected: bool = false:
	set(value):
		selected = value
		_update_selected()
@export var locked: bool = false:
	set(value):
		locked = value
		_update_locked()
@export var button_prompt: String = "0":
	set(value):
		button_prompt = value
		_update_button_prompt()

@onready var img_container: TextureRect = $Ability
@onready var pip: TextureRect = $ap_cost/ap_pip
@onready var pip_holder: HBoxContainer = $ap_cost
@onready var selected_indicator: CanvasItem = $Selected
@onready var locked_indicator: CanvasItem = $Locked
@onready var amt_holder: Label = %Amount
@onready var amt_parent: CanvasItem = $Amount_Holder
@onready var button_picker: Control = $Button_Picker

func _ready() -> void:
	pip.visible = false
	selected_indicator.visible = selected
	
	_update_image()
	_build_ap_cost(cost)
	_update_amount()
	_update_selected()
	_update_locked()
	_update_button_prompt()
	
func _update_image() -> void:
	if is_node_ready() and img_container:
		img_container.texture = img
		
func _update_amount() -> void:
	if is_node_ready() and amt_holder:
		amt_holder.text = str(amount)
		amt_parent.visible = amount > 0
		
func _update_selected() -> void:
	if is_node_ready() and selected_indicator:
		selected_indicator.visible = selected

func _update_locked() -> void:
	if is_node_ready() and locked_indicator:
		locked_indicator.visible = locked
		img_container.visible = !locked
		amt_parent.visible = !locked
		pip_holder.visible = !locked

func _build_ap_cost(c: int) -> void:
	for child in pip_holder.get_children():
		if child != pip:
			child.queue_free()
	for i in range(c):
		var p: TextureRect = pip.duplicate()
		p.visible = true
		pip_holder.add_child(p)

func _update_button_prompt() -> void:
	if is_node_ready() and button_picker:
		button_picker.button_prompt = button_prompt
