@tool
extends Control


@export var img: CompressedTexture2D = null: 
	set(value):
		img = value
		_update_image()
@export var max_ap: int = 0:
	set(value):
		max_ap = maxi(value, 0)
		ap = mini(ap, max_ap)
		_update_ap()
@export var ap: int = 0:
	set(value):
		ap = clampi(value, 0, max_ap)
		_update_ap()
@export var level: int = 0:
	set(value):
		level = value
		_update_level()
@export var unit_name: String = "name":
	set(value):
		unit_name = value
		_update_name()

@export var placeholder: CompressedTexture2D = preload("res://art/textures/Placeholder_Portrait_Normal.png")
@export var ap_full: Texture2D
@export var ap_consumed: Texture2D

@onready var img_container: TextureRect = $Character_Texture
@onready var ap_asset: TextureRect = %ap_usable 
@onready var ap_container: HBoxContainer = $ActionPoints
@onready var level_container: CanvasItem = %Level
@onready var name_container: Label = $CenterContainer/Name
func _ready() -> void:
	if ap_asset:
		ap_asset.visible = false
	_update_image()
	_update_ap()
	_update_level()
	_update_name()
func _update_image() ->void:
	if is_node_ready() and img_container:
		img_container.texture = img if img != null else placeholder
	
func _update_ap() -> void:
	if is_node_ready():
		_build_ap(ap, max_ap)

func _update_level() -> void:
	if is_node_ready() and level_container:
		level_container.text = str(level)
func _update_name() -> void:
	if is_node_ready():
		name_container.text = unit_name

func _build_ap(current: int, total: int) -> void:
	if not is_node_ready() or not ap_container or not ap_asset:
		return
		
	for child in ap_container.get_children():
		if child != ap_asset:
			child.free()
			
	for i in range(total):
		var icon: TextureRect = ap_asset.duplicate()
		icon.visible = true
		icon.texture = ap_full if i < current else ap_consumed
		ap_container.add_child(icon)
