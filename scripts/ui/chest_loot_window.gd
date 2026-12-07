extends PopupBase
class_name ChestLootWindow

signal entry_selected(entry: LootEntry)
signal name_selected(c: Character)

#Loot List
@onready var entry_list: VBoxContainer = %EntryList
@onready var loot_row_template: Button = %LootRowTemplate
@onready var leave_button: Button = %LeaveButton
#Name list
@onready var name_panel: PanelContainer = %NamePanel
@onready var unit_list: VBoxContainer = %UnitList
#Character panel
@onready var character_panel: PanelContainer = %CharacterPanel
@onready var name_label: Label = %NameLabel
@onready var name_button_template: Button = %NameButtonTemplate
@onready var portrait: TextureRect = %Portrait
@onready var stats_label: Label = %StatsLabel
@onready var stats_label_2: Label = %StatsLabel2
@onready var weapon: TextureRect = %WeaponIcon
@onready var weapon_stats_label: Label = %WeaponStatsLabel
@onready var ability_bar: HBoxContainer = %AbilityBar

var _selected_loot: LootEntry = null
const MAX_SLOTS: int = 5
# TODO: Compare Window to confirm give loot to unit

var _entries: Array[LootEntry] = []
var _rows: Dictionary = {}

func _ready() -> void:
	hide()
	name_panel.hide()
	character_panel.hide()

func _give_loot(entry: LootEntry, unit: Character) -> void:
	pass

#region Loot List
func fill_loot_list(entries: Array[LootEntry]) -> void:
	_entries = entries
	_rebuild_loot_list()

func _rebuild_loot_list() -> void:
	for child: Node in entry_list.get_children():
		child.queue_free()
	_rows.clear()
	var first: LootEntry = null
	for e: LootEntry in _entries:
		if e.resolved:
			continue
		var row: Button = _make_loot_row(e)
		entry_list.add_child(row)
		_rows[e] = row
		if first == null:
			first = e
	if first != null:
		_on_loot_pressed(first)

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
	_selected_loot = entry
	_open_name_list()
#endregion

#region Name List
func _on_name_pressed(c: Character) -> void:
	print("Pressed ", c.data.unit_name)
	name_selected.emit(name)
	_open_character_panel()

func _open_name_list() -> void:
	for child: Node in unit_list.get_children():
		unit_list.remove_child(child)
		child.queue_free()
	for c: Character in Main.get_party():
		var b: Button = name_button_template.duplicate() as Button
		b.text = c.data.unit_name
		b.focus_mode = Control.FOCUS_ALL
		b.focus_entered.connect(_on_name_focused.bind(c))
		b.pressed.connect(_on_name_chosen.bind(c))
		b.visible = true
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
	print("Chosen: ", c.data.unit_name)
#endregion

#region Char Panel
func _show_character_panel(c: Character) -> void:
	_clear_panel()
	_fill_action_bar(c)
	_set_wep_slot(c)
	_update_char_panel(c)
	character_panel.show()

func _update_char_panel(c: Character) -> void:
	portrait.texture = c.portrait if c.portrait != null else null
	name_label.text = c.data.unit_name
	stats_label.text = "HEALTH: %d / %d\nSANITY: %d / %d\nRESISTANCE: %d\nDEFENCE: %d\nSTABILITY: %d" % [
	c.state.current_health, c.state.max_health,
	c.state.current_sanity, c.state.max_sanity,
	c.state.resistance,
	c.state.defense,
	c.state.stability,
	]
	stats_label_2.text = "STRENGTH: %d\nMIND: %d\nSPEED: %d\nENDURANCE: %d\nFOCUS: %d" % [
		c.data.strength,
		c.data.mind,
		c.data.speed,
		c.data.endurance,
		c.data.focus,
	]

func _fill_action_bar(c: Character) -> void:
	var slots: Array[Node] = ability_bar.get_children()
	print("AbilityBar children: ", slots.size(), " | unit: ", c.data.unit_name, " skills: ", c.state.skills.size())
	for i in mini(MAX_SLOTS, slots.size()):
		var slot: Control = slots[i] as Control
		var icon: TextureRect = slot.find_child("Icon", true, false)
		var quantity: Label = slot.find_child("Quantity", true, false)
		print("  slot ", i, ": ", slot.name, " icon=", icon, " qty=", quantity)
		if icon == null:
			push_error("Slot %d missing Icon or Quantity child: %s" % [i, slot.name])
			continue
		if i < c.state.skills.size() and c.state.skills[i] != null:
			var s: Skill = c.state.skills[i]
			icon.texture = s.icon
			slot.tooltip_text = "%s\n%s" % [s.skill_name, s.tooltip]
			if quantity != null:
				quantity.visible = s.has_quantity
				quantity.text = "x%d" % int(c.state.item_quantities.get(s.skill_id, 0))
		else:
			icon.texture = null
			slot.tooltip_text = ""
			if quantity != null:
				quantity.visible = false

func _set_wep_slot(c: Character) -> void:
	if c.state.weapon != null:
		weapon.texture = c.state.weapon.weapon_icon
		weapon_stats_label.text = "%s\nDAMAGE: %d\nMIN RANGE: %d\nMAX RANGE: %d\nCRIT: %d\n" % [
		c.state.weapon.weapon_name,
		c.state.weapon.damage_modifier,
		c.state.weapon.min_range,
		c.state.weapon.max_range,
		c.state.weapon.weapon_critical,
	]
	else:
		weapon.texture = null

func _highlight_matching_type(t: LootEntry) -> void:
	#This disables parts of the char panel based on the loot type selected
	var _loot_type:= t.type
	match _loot_type:
		LootEntry.Type.WEAPON:
			#inventory ignore input + grayed out
			pass
		LootEntry.Type.ITEM:
			#weapon and skill ignore input + grayed out
			pass
		LootEntry.Type.SKILL:
			#weapon and item ignore input + grayed out
			pass

func _on_item_given() -> void:
	#this runs when the player clicks the weapon slot button
	#if empty, then give - else, open swap window.
	#window reads "replace 'current' with 'new'? YES/NO
	pass

func _on_ability_given() -> void:
	#this runs when the player clicks the weapon slot button
	#if empty, then give - else, open swap window
	#window reads "replace 'current' with 'new'? YES/NO
	pass

func _on_weapon_given(c: Character, currentw: Weapon, neww: Weapon) -> void:
	#this runs when the player clicks the weapon slot button
	#if empty, then give (rarely happens) - else, swap window
	#window reads "replace 'current' with 'new'? YES/NO
	if currentw == null:
		Main.level.c.weapon = neww
	else:
		_open_swap_panel()

func _run_confirmation_panel() -> void:
	# Name got 'Loot'!
	pass

func _clear_panel() -> void:
	portrait.texture = null
#endregion

#region Swap Panel
func _open_swap_panel() -> void:
	pass

func _fill_swap_panel() -> void:
	pass
#endregion

func open() -> void:
	print("Loot Window opened.")
	show()
	await get_tree().process_frame
	_set_focus_loot()

func close() -> void:
	print("Loot Window closed.")
	_clear_panel()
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
