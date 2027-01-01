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

func prepare_chest_loot(chapter: int) -> bool:
	if not rolled:
		if randomize_loot:
			if loot_table == null:
				push_error("Chest is random but has no loot table.")
				is_opened = false
				return false
			## TODO: replace '1' with Main.level.chapter
			entries = loot_table.roll_loot(1) 
		else:
			entries = _entries_from_drops(fixed_loot)
		rolled = true
	return not entries.is_empty()

func _entries_from_drops(drops: Array[LootDrop]) -> Array[LootEntry]:
	var out: Array[LootEntry] = []
	for d: LootDrop in drops:
		if d == null or d.id == "":
			push_warning("Chest has an empty fixed loot entry.")
			continue
		var valid: bool = false
		if d.type == LootEntry.Type.WEAPON:
			valid = WeaponRegistry.get_weapon(d.id) != null
		else:
			valid = SkillRegistry.get_skill(d.id) != null
		if not valid:
			push_warning("Fixed loot id not found in registry: " + d.id)
			continue
		var e: LootEntry = LootEntry.new()
		e.type = d.type
		e.id = d.id
		e.amount = d.amount
		out.append(e)
	return out

func is_empty() -> bool:
	if not rolled or entries.is_empty():
		return false
	for e: LootEntry in entries:
		if not e.resolved:
			return false
	return true

func delete_if_empty() -> void:
	if is_empty():
		queue_free()
