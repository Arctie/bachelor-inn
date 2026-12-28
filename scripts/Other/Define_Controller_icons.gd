@tool
extends Node

enum ButtonId {
	DPAD_UP,
	DPAD_RIGHT,
	DPAD_DOWN,
	DPAD_LEFT,
	BTN_UP,
	BTN_RIGHT,
	BTN_DOWN,
	BTN_LEFT,
	JOY_L_UP,
	JOY_L_RIGHT,
	JOY_L_DOWN,
	JOY_L_LEFT,
	JOY_R_UP,
	JOY_R_RIGHT,
	JOY_R_DOWN,
	JOY_R_LEFT,
	LT,
	RT,
	LB,
	RB,
}

var buttons_array: Array[String] = [
	"dpad_up",
	"dpad_right",
	"dpad_down",
	"dpad_left",
	"btn_up",
	"btn_right",
	"btn_down",
	"btn_left",
	"joy_l_up",
	"joy_l_right",
	"joy_l_down",
	"joy_l_left",
	"joy_r_up",
	"joy_r_right",
	"joy_r_down",
	"joy_r_left",
	"lt",
	"rt",
	"lb",
	"rb"
]


func get_selected_button_name() -> String:
	return buttons_array[selected_button]
	
#code under this is for the tile selector, im saving it but it was a very stupid implementation ngl
@export var img_tiles: Vector2i = Vector2i(10, 2): ## X is width in tiles Y is height in tiles!
	set(value):
		img_tiles = Vector2i(maxi(1, value.x), maxi(1, value.y))
		selected = selected
		_update_selected()

@export var region_size: Vector2i = Vector2i(11, 12): ## Size of a single tile in pixels
	set(value):
		region_size = Vector2i(maxi(1, value.x), maxi(1, value.y))
		_update_selected()
		
@export var img: Texture2D = preload("res://art/textures/UI/UI_Controller_Buttons_Atlas.png"):
	set(value):
		img = value
		_update_selected()
		
@export var selected_button: ButtonId = ButtonId.DPAD_UP:
	set(value):
		selected_button = value
		selected = value 
		_update_selected()

var selected: int = 0

@onready var icon_container: TextureRect = $TextureRect

func _ready() -> void:
	_update_selected()

func _get_total_tiles() -> int:
	return maxi(1, img_tiles.x * img_tiles.y)

func _update_selected() -> void:
	if not is_node_ready() or icon_container == null or img == null:
		return
	var total_tiles: int = _get_total_tiles()
	var index: int = clampi(selected, 0, total_tiles - 1)
	
	var col: int = index % img_tiles.x
	var row: int = index / img_tiles.x
	var tile_pos: Vector2i = Vector2i(col * region_size.x, row * region_size.y)
	
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = img
	atlas.region = Rect2(tile_pos, Vector2i(region_size))
	icon_container.texture = atlas
