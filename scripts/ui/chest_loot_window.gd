extends PopupBase
class_name ChestLootWindow

@onready var entry_list: VBoxContainer = %EntryList
@onready var loot_row: Button = %LootRowTemplate
@onready var leave_button: Button = %LeaveButton
@onready var name_panel: PanelContainer = %NamePanel
@onready var name_button: Button = %NameButton
@onready var character_panel: PanelContainer = %CharacterPanel
# Icon, Stats (which updates), Weapon Slot, Ability Bar
# Compare Window when weapon

var _entries: Array[LootEntry] = []
var _rows: Dictionary = {}

func _ready() -> void:
	hide()
	name_panel.hide()
	character_panel.hide()

func fill_loot_list(entries: Array[LootEntry]) -> void:
	_entries = entries
	_rebuild_list()

func _rebuild_list() -> void:
	pass

func _fill_loot_row() -> void:
	# Builds / duplicates loot row
	pass

func _display_name(e: LootEntry) -> String:
	return ""

func _get_icon(e: LootEntry) -> void: #Texture2D:
	pass

func _resolve_loot(e: LootEntry) -> void:
	# remove loot from list when fetched
	pass

func _on_loot_pressed() -> void:
	pass

func open() -> void:
	print("Loot Window opened.")
	show()

func close() -> void:
	print("Loot Window closed.")
	hide()

func _on_leave_button_pressed() -> void:
	pass # Replace with function body.



## Needs to:
# show window
# populate loot window with icon, name and description
# populate name list
# show character window with all inventory and stats
# 
# hold focus on item when clicked
# swap inventory for said char
# 
