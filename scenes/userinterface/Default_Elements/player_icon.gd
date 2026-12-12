@tool
extends Control

@export var img: CompressedTexture2D = null: 
	set = _set_icon
@onready var tex_rect: TextureRect = %Character_Texture
@export var placeholder: CompressedTexture2D = preload("res://art/textures/Placeholder_Portrait_Normal.png")

func _set_icon(img: CompressedTexture2D) ->void:
	img = img
	if is_node_ready():
		_apply_portrait(img)
	
func _apply_portrait(img: CompressedTexture2D) -> void:
	tex_rect.texture = img if img != null else placeholder
