extends Node3D
class_name Chest

#enum LootType { WEAPON, SKILL, ITEM }

#@export var loot_type: LootType = LootType.WEAPON
@export var fixed_loot: Array[LootDrop] = [] 
#@export var weapon_id: String = ""
#@export var skill_id_1: String = ""
#@export var skill_id_2: String = ""
#@export var skill_id_3: String = ""
#@export var item_id: String = ""
@export var item_amount: int = 1
@export var dialogue_timeline: String = "" ## WTF is this about?
@export var randomize_loot: bool = false
@export var loot_table: LootTable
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
