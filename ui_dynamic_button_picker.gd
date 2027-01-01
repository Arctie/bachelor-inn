@tool
extends Control
@export var button_prompt: String = "0": 
	set(value):
		button_prompt = value
		_update_prompt()
@onready var label_container: Label = %Label

func _ready() -> void:
	_update_prompt()

func _update_prompt() -> void:
	if is_node_ready() and label_container:
		label_container.text = button_prompt



#code under this is for the tile selector, im saving it but it was a very stupid implementation ngl
#@export var img_tiles: Vector2i = Vector2i(10, 2): ## X is width in tiles Y is height in tiles!
	#set(value):
		#img_tiles = Vector2i(maxi(1, value.x), maxi(1, value.y))
		#selected = selected
		#_update_selected()
#
#@export var region_size: Vector2i = Vector2i(11, 12): ## Size of a single tile in pixels
	#set(value):
		#region_size = Vector2i(maxi(1, value.x), maxi(1, value.y))
		#_update_selected()
		#
#@export var img: Texture2D = preload("res://art/textures/UI/UI_Buttons_Atlas.png"):
	#set(value):
		#img = value
		#_update_selected()
		#
#@export var selected: int = 0:
	#set(value):
		#var total_tiles:int = _get_total_tiles()
		#selected = clampi(value, 0, total_tiles -1)
		#_update_selected()
#
#
#@onready var icon_container: CanvasItem = $Button_UI
#
#func _ready() -> void:
	#_update_selected()
#
#func _get_total_tiles() -> int:
	#return maxi(1, img_tiles.x * img_tiles.y)
#
#func _update_selected() -> void:
	#if not is_node_ready() or icon_container == null or img == null:
		#return
	#var total_tiles: int = _get_total_tiles()
	#var index: int = clampi(selected, 0, total_tiles - 1)
	#
	#var col: int = index % img_tiles.x
	#var row: int = index / img_tiles.x
	#var tile_pos: Vector2i = Vector2i(col * region_size.x, row * region_size.y)
	#
	#var atlas: AtlasTexture = AtlasTexture.new()
	#atlas.atlas = img
	#atlas.region = Rect2(tile_pos, Vector2i(region_size))
	#icon_container.texture = atlas
