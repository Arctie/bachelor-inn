@tool
extends Control


@export var img: CompressedTexture2D = null: 
	set = _set_icon
@onready var tex_rect: TextureRect = %Character_Texture
@export var placeholder: CompressedTexture2D = preload("res://art/textures/Placeholder_Portrait_Normal.png")
@export var ap_full: Texture2D
@export var ap_consumed: Texture2D

@onready var ap_asset: TextureRect = %ap_usable 
@onready var ap_container: HBoxContainer = $ActionPoints

var c_img: CompressedTexture2D = null

func _ready() -> void:
	ap_asset.visible = false
	_apply_portrait(c_img)
	_build_ap(3,5)
func _set_icon(img: CompressedTexture2D) ->void:
	img = img
	if is_node_ready():
		_apply_portrait(img)
	
func _apply_portrait(p: CompressedTexture2D) -> void:
	tex_rect.texture = p if p != null else placeholder

func _build_ap(current: int, total: int) -> void:
	for child in ap_container.get_children():
		if child != ap_asset:
			child.queue_free()
	for i in range(total):
		var p: TextureRect = ap_asset.duplicate()
		p.visible = true
		p.texture = ap_full if i < current else ap_consumed
		ap_container.add_child(p)
