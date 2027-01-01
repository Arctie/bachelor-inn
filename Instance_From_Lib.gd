extends MeshInstance3D

@export var Lib: MeshLibrary
@export var Mat: ShaderMaterial

func _ready() -> void:
	mesh = Lib.get_item_mesh(2)
	
