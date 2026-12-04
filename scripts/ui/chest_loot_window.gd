extends PopupBase
class_name ChestLootWindow

signal entry_selected(entry: LootEntry)
signal name_selected(c: Character)

@onready var entry_list: VBoxContainer = %EntryList
@onready var loot_row_template: Button = %LootRowTemplate
@onready var leave_button: Button = %LeaveButton

@onready var name_panel: PanelContainer = %NamePanel
@onready var unit_list: VBoxContainer = %UnitList
@onready var name_button: Button = %NameButton

@onready var character_panel: PanelContainer = %CharacterPanel
@onready var name_label: Label = %NameLabel
@onready var name_button_template: Button = %NameButtonTemplate
@onready var portrait: TextureRect = %Portrait
@onready var hp: Label = $HBoxContainer/CharacterPanel/StatWindow/HBoxPortraitAndStats/VBoxStats/HPLabel
@onready var sanity: Label = $HBoxContainer/CharacterPanel/StatWindow/HBoxPortraitAndStats/VBoxStats/SanityLabel
@onready var str: Label = $HBoxContainer/CharacterPanel/StatWindow/HBoxPortraitAndStats/VBoxStats/STRLabel
@onready var speed: Label = $HBoxContainer/CharacterPanel/StatWindow/HBoxPortraitAndStats/VBoxStats/SPEEDLabel
@onready var mind: Label = $HBoxContainer/CharacterPanel/StatWindow/HBoxPortraitAndStats/VBoxStats/MINDLabel
@onready var focus: Label = $HBoxContainer/CharacterPanel/StatWindow/HBoxPortraitAndStats/VBoxStats/FOCLabel
@onready var end: Label = $HBoxContainer/CharacterPanel/StatWindow/HBoxPortraitAndStats/VBoxStats/ENDLabel

var _selected_loot: LootEntry = null

# Icon, Stats (which updates), Weapon Slot, Ability Bar
# Compare Window when weapon

var _entries: Array[LootEntry] = []
var _rows: Dictionary = {}

func _ready() -> void:
	hide()
	name_panel.hide()
	character_panel.hide()

#region Loot List
func fill_loot_list(entries: Array[LootEntry]) -> void:
	_entries = entries
	_rebuild_loot_list()

func _rebuild_loot_list() -> void:
	for child: Node in entry_list.get_children():
		child.queue_free()
	_rows.clear()
	for e: LootEntry in _entries:
		if e.resolved:
			continue
		var row: Button = _make_loot_row(e)
		entry_list.add_child(row)
		_rows[e] = row

func _make_loot_row(e: LootEntry) -> Button:
	var row: Button = loot_row_template.duplicate() as Button
	row.visible = true
	var box: Node = row.get_node("MarginContainer/VBoxContainer")
	box.get_node("HBoxContainer/Icon").texture = _get_loot_icon(e)
	var quantity: String = (" x%d" % e.amount) if e.amount > 1 else ""
	box.get_node("HBoxContainer/NameLabel").text = _get_display_name(e) + quantity
	box.get_node("DescriptionLabel").text = _description_for(e)
	row.pressed.connect(_on_loot_pressed.bind(e))
	return row

func _get_loot_icon(e: LootEntry) -> Texture2D:
	if e.type == LootEntry.Type.WEAPON:
		var w: Weapon = WeaponRegistry.get_weapon(e.id)
		return w.weapon_icon if w != null else null
	var s: Skill = SkillRegistry.get_skill(e.id)
	return s.icon if s != null else null

func _get_display_name(e: LootEntry) -> String:
	if e.type == LootEntry.Type.WEAPON:
		var w: Weapon = WeaponRegistry.get_weapon(e.id)
		return w.weapon_name if w != null else e.id
	var s: Skill = SkillRegistry.get_skill(e.id)
	return s.skill_name if s != null else e.id

func _description_for(e: LootEntry) -> String:
	if e.type == LootEntry.Type.WEAPON:
		var w: Weapon = WeaponRegistry.get_weapon(e.id)
		if w == null:
			return ""
		return "DMG %+d  RNG %d-%d  CRIT %d" % [w.damage_modifier, w.min_range, w.max_range, w.weapon_critical]
	var s: Skill = SkillRegistry.get_skill(e.id)
	return s.tooltip if s != null else ""

func _resolve_loot(e: LootEntry) -> void:
	var row: Button = _rows.get(e, null)
	if row != null:
		row.disabled = true
		row.modulate = Color(0.5, 0.5, 0.5)

func _on_loot_pressed(entry: LootEntry) -> void:
	print("Selected loot entry: ", entry.id)
	entry_selected.emit(entry)
	_open_name_list()
#region end

#region Name List
func _on_name_pressed(c: Character) -> void:
	print("Pressed ", c.data.unit_name)
	name_selected.emit(name)
	_open_character_panel()

func _open_name_list() -> void:
	for child: Node in unit_list.get_children():
		child.queue_free()
	for c: Character in Main.get_party():
		var b: Button = name_button_template.duplicate() as Button
		b.text = c.data.unit_name
		b.focus_mode = Control.FOCUS_ALL
		b.focus_entered.connect(_on_name_focused.bind(c))
		b.pressed.connect(_on_name_chosen.bind(c))
		unit_list.add_child(b)
	name_panel.show()
	await get_tree().process_frame
	if unit_list.get_child_count() > 0:
		(unit_list.get_child(0) as Button).grab_focus()

func _open_character_panel() -> void:
	print("Called Open Character Panel")
	character_panel.show()

func _on_name_focused(c: Character) -> void:
	print("Focused: ", c.data.unit_name)
	_show_character_panel(c)

func _on_name_chosen(c: Character) -> void:
	#print("Started to give ", _selected_loot.id, " to ", c.data.unit_name)
	#character_panel.show()
	print("Opening Character Panel")
#region end

#region Char Panel
func _show_character_panel(c: Character) -> void:
	# fill char panel
	_clear_panel()
	portrait.texture = c.data.portrait
	name_label.text = c.data.unit_name
	hp.text = str(c.state.current_health) + " / " + str(c.state.max_health)
	sanity.text = str(c.state.current_sanity) + " / " + str(c.state.max_sanity)
	str.text = str(c.data.strength)
	speed.text = str(c.data.speed)
	mind.text = str(c.data.mind)
	focus.text = str(c.data.focus)
	end.text = str(c.data.endurance)
	character_panel.show()

func _clear_panel() -> void:
	portrait.texture = null
	name_label.text = ""
	hp.text = ""
	sanity.text = ""
	str.text = ""
	speed.text = ""
	mind.text = ""
	focus.text = ""
	end.text = ""
#region end

func open() -> void:
	print("Loot Window opened.")
	show()
	await get_tree().process_frame
	_set_focus_loot()

func close() -> void:
	print("Loot Window closed.")
	get_viewport().gui_release_focus()
	hide()

func _set_focus_loot() -> void:
	for child: Node in entry_list.get_children():
		var b: Button = child as Button
		if b != null and not b.disabled and not b.is_queued_for_deletion():
			b.grab_focus()
			return
	leave_button.grab_focus()

func _set_focus_name() -> void:
	for child: Node in unit_list.get_children():
		var b: Button = child as Button
		if b != null and not b.disabled and not b.is_queued_for_deletion():
			b.grab_focus()
			return
	#leave_button.grab_focus()

func clear_focus() -> void:
	pass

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
