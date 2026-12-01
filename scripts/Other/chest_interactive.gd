extends Node3D
class_name Chest

@export var randomize_loot: bool = false
@export var loot_table: LootTable
@export var fixed_loot: Array[LootDrop] = [] 

var entries: Array[LootEntry] = []
var rolled: bool = false
var is_opened: bool = false
var is_looted: bool = false

func _ready() -> void:
	add_to_group("chests")

func delete_if_empty() -> void:
	if not rolled:
		return
	for e: LootEntry in entries:
		if not e.resolved:
			return
	queue_free()
