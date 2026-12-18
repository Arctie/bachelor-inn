extends PopupBase
class_name ChestLootWindow

signal entry_selected(entry: LootEntry)
signal name_selected(c: Character)

const COLOR_BETTER: Color = Color(0.4, 0.7, 1.0)
const COLOR_WORSE: Color = Color(1.0, 0.4, 0.4)
const COLOR_GRAY: Color = Color(0.5, 0.5, 0.5)
const COLOR_WHITE: Color = Color(1.0, 1.0, 1.0)
const WEAPON_STAT_NAMES: Array[String] = ["DAMAGE", "MIN RANGE", "MAX RANGE", "CRIT"]
const WEAPON_HIGHER_IS_BETTER: Array[bool] = [true, false, true, true]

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
@onready var weapon_button: Button = %WeaponButton
@onready var weapon_texture: TextureRect = %WeaponIcon
@onready var weapon_name: Label = %WeaponNameLabel
@onready var weapon_stats_label: Label = %WeaponStatsLabel
@onready var ability_bar: HBoxContainer = %AbilityBar
#SwapPAnel
@onready var swap_panel: PanelContainer = $SwapPanel
@onready var confirm_button: Button = %YesButton
@onready var cancel_button: Button = %NoButton
@onready var current_stats: VBoxContainer = %CurrentStats
@onready var new_stats: VBoxContainer = %NewStats

var _target: Character = null
var _selected_loot: LootEntry = null
const MAX_SLOTS: int = 5
# TODO: Compare Window to confirm give loot to unit

var _entries: Array[LootEntry] = []
var _rows: Dictionary = {}

func _ready() -> void:
	hide()
	name_panel.hide()
	character_panel.hide()
	swap_panel.hide()
	_prepare_add_buttons()

func _prepare_add_buttons() -> void:
	var slots: Array[Node] = ability_bar.get_children()
	for i: int in slots.size():
		var b: Button = slots[i].find_child("AddButton", true, false) as Button
		if b != null:
			b.pressed.connect(_on_ability_slot_pressed.bind(i))

func _update_slot_buttons(c: Character, t: LootEntry) -> void:
	if t == null:
		return
	var slots: Array[Node] = ability_bar.get_children()
	var is_gear: bool = t.type != LootEntry.Type.WEAPON
	var loot_skill: Skill = SkillRegistry.get_skill(t.id) if is_gear else null
	var count: int = c.state.skills.size()
	var full: bool = count >= MAX_SLOTS
	for i: int in mini(MAX_SLOTS, slots.size()):
		var slot: Control = slots[i] as Control
		var b: Button = slot.find_child("AddButton", true, false) as Button
		if b == null:
			continue
		slot.modulate = Color.WHITE if is_gear else COLOR_GRAY
		if not is_gear:
			b.visible = false
			continue
		var filled: bool = i < count and c.state.skills[i] != null
		var stacks: bool = filled and loot_skill != null and loot_skill.has_quantity \
				and c.state.skills[i].skill_id == loot_skill.skill_id
		if stacks or i == count:
			b.visible = true
			b.text = "Add"
		elif full and filled:
			b.visible = true
			b.text = "Replace"
		else:
			b.visible = false

func _give_loot(entry: LootEntry, _unit: Character) -> void:
	entry.resolved = true
	entry.taken = true
	_resolve_loot(entry)
	name_panel.hide()
	character_panel.hide()
	_selected_loot = null
	if _entries.all(func(e: LootEntry) -> bool: return e.resolved):
		closed.emit("done")
	else:
		_set_focus_loot()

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

#func _get_loot_icon(e: LootEntry) -> Texture2D:
	#if e.type == LootEntry.Type.WEAPON:
		#var w: Weapon = WeaponRegistry.get_weapon(e.id)
		#return w.weapon_icon if w != null else null
	#var s: Skill = SkillRegistry.get_skill(e.id)
	#return s.icon if s != null else null
#
#func _get_display_name(e: LootEntry) -> String:
	#if e.type == LootEntry.Type.WEAPON:
		#var w: Weapon = WeaponRegistry.get_weapon(e.id)
		#return w.weapon_name if w != null else e.id
	#var s: Skill = SkillRegistry.get_skill(e.id)
	#return s.skill_name if s != null else e.id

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
	_highlight_matching_type(_selected_loot)
	_open_name_list()
#endregion

#region Name List
func _on_name_pressed(c: Character) -> void:
	print("Pressed ", c.data.unit_name)
	_target = c
	name_selected.emit(c)
	_highlight_matching_type(_selected_loot)
	_open_character_panel()

func _open_name_list() -> void:
	for child: Node in unit_list.get_children():
		unit_list.remove_child(child)
		child.queue_free()
	var start_unit: Character = Main.level.selected_unit
	var auto_focus_button: Button = null
	for c: Character in Main.get_party():
		var b: Button = name_button_template.duplicate() as Button
		b.text = c.data.unit_name
		b.focus_mode = Control.FOCUS_ALL
		b.focus_entered.connect(_on_name_focused.bind(c))
		b.pressed.connect(_on_name_pressed.bind(c))
		b.visible = true
		unit_list.add_child(b)
		if c == start_unit or auto_focus_button == null:
			auto_focus_button = b
	name_panel.show()
	await get_tree().process_frame
	if auto_focus_button == null:
		return
	auto_focus_button.grab_focus()
	if _target == null:
		auto_focus_button.pressed.emit()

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
	_highlight_matching_type(_selected_loot)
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
	for i: int in mini(MAX_SLOTS, slots.size()):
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
		weapon_texture.texture = c.state.weapon.weapon_icon
		weapon_name.text = c.state.weapon.weapon_name
		weapon_stats_label.text = " %d\n %d\n %d\n %d\n" % [
		c.state.weapon.damage_modifier,
		c.state.weapon.min_range,
		c.state.weapon.max_range,
		c.state.weapon.weapon_critical,
	]
	else:
		weapon_texture.texture = null
		weapon_name.text = "Unarmed"
		weapon_stats_label.text = "1\n1\n1\n1\n"

func _highlight_matching_type(t: LootEntry) -> void:
	#This disables parts of the char panel based on the loot type selected
	if t == null:
		return
	var is_weapon: bool = t.type == LootEntry.Type.WEAPON
	_set_enabled(weapon_button, is_weapon)
	for node: Node in ability_bar.get_children():
		var slot: Container = node as Container
		if slot != null:
			slot.modulate = COLOR_GRAY if is_weapon else Color.WHITE

func _set_enabled(b: Button, on: bool) -> void:
	if b == null:
		return
	b.disabled = not on
	b.modulate = Color.WHITE if on else COLOR_GRAY
	
func _on_item_given() -> void:
	#this runs when the player clicks the item slot button
	#if empty, then give - else, open swap window.
	#window reads "replace 'current' with 'new'? YES/NO
	pass

func _on_ability_given(slot: int) -> void:
	#this runs when the player clicks the ability slot button
	#if empty, then give - else, open swap window
	#window reads "replace 'current' with 'new'? YES/NO
	pass

func _on_weapon_given() -> void:
	#this runs when the player clicks the weapon slot button
	#if empty, then give - else, open swap window
	#window reads "replace 'current' with 'new'? YES/NO
	pass

func _on_weapon_button_pressed() -> void:
	if _selected_loot == null or _target == null:
		return
	if _selected_loot.type != LootEntry.Type.WEAPON:
		return
	var new_wep: Weapon = WeaponRegistry.get_weapon(_selected_loot.id)
	if new_wep == null:
		push_error("Unknown weapon id: %s" % _selected_loot.id)
		return
	var current_wep: Weapon = _target.state.weapon
	if current_wep == null:
		_equip_weapon(new_wep)
	else:
		#_open_swap_panel(current_wep, _selected_loot)
		_open_swap_panel(LootEntry.Type.WEAPON, current_wep.weapon_id, LootEntry.Type.WEAPON, _selected_loot.id)

func _on_ability_slot_pressed(slot: int) -> void:
	print("Ability slot pressed: ", slot)
	if _selected_loot == null or _target == null:
		return
	if _selected_loot.type == LootEntry.Type.WEAPON:
		return
	_on_ability_given(slot)

func _equip_weapon(w: Weapon) -> void:
	_target.state.weapon = w
	_set_wep_slot(_target)
	_give_loot(_selected_loot, _target)

func _run_confirmation_panel() -> void:
	# Name got 'Loot'!
	pass

func _clear_panel() -> void:
	portrait.texture = null
#endregion

#region Swap Panel
func _open_swap_panel(cur_type: LootEntry.Type, cur_id: String, new_type: LootEntry.Type, new_id: String) -> void:
	print("SwapPanel Should Open Now.")
	_fill_swap_panel(cur_type, cur_id, new_type, new_id)
	swap_panel.show()
	await get_tree().process_frame
	confirm_button.grab_focus()

#func _fill_swap_column(stats_box: Control, rows: Array[Dictionary], type: LootEntry.Type, id: String) -> void:
	#var icon: TextureRect = column.find_child("Icon", true, false) as TextureRect
	#var title: Label = column.find_child("Name", true, false) as Label
	#if icon != null:
		#icon.texture = _icon_for(type, id)
	#if title != null:
		#title.text = _name_for(type, id)
	#for child: Node in stats_box.get_children():
		#stats_box.remove_child(child)
		#child.queue_free()
	#for r: Dictionary in rows:
		#var l: Label = Label.new()
		#l.text = ("%s: %s" % [r["label"], r["value"]]) if r["label"] != "" else str(r["value"])
		#stats_box.add_child(l)

func _fill_swap_panel(cur_type: LootEntry.Type, cur_id: String, new_type: LootEntry.Type, new_id: String) -> void:
	var old_rows: Array[Dictionary] = _stat_rows(cur_type, cur_id)
	var new_rows: Array[Dictionary] = _stat_rows(new_type, new_id)
	#_fill_swap_column(current_stats, old_rows, cur_type, cur_id)
	#_fill_swap_column(new_stats, new_rows, new_type, new_id)
	var labels: Array[Node] = new_stats.get_children()
	for i: int in mini(old_rows.size(), new_rows.size()):
		if new_rows[i]["compare"]:
			_tint(labels[i] as Label, new_rows[i]["value"], old_rows[i]["value"], new_rows[i]["higher"])

func _stat_rows(type: LootEntry.Type, id: String) -> Array[Dictionary]:
	match type:
		LootEntry.Type.WEAPON:
			var w: Weapon = WeaponRegistry.get_weapon(id)
			if w == null:
				return []
			return [
				{"label": "DAMAGE", "value": w.damage_modifier, "higher": true, "compare": true},
				{"label": "MIN RANGE", "value": w.min_range, "higher": false, "compare": true},
				{"label": "MAX RANGE", "value": w.max_range, "higher": true, "compare": true},
				{"label": "CRIT", "value": w.weapon_critical, "higher": true, "compare": true},
			]
		LootEntry.Type.SKILL, LootEntry.Type.ITEM:
			var s: Skill = SkillRegistry.get_skill(id)
			if s == null:
				return []
			return [
				{"label": "", "value": s.tooltip, "higher": true, "compare": false},
			]
	return []

func _icon_for(type: LootEntry.Type, id: String) -> Texture2D:
	if type == LootEntry.Type.WEAPON:
		var w: Weapon = WeaponRegistry.get_weapon(id)
		return w.weapon_icon if w != null else null
	var s: Skill = SkillRegistry.get_skill(id)
	return s.icon if s != null else null

func _name_for(type: LootEntry.Type, id: String) -> String:
	if type == LootEntry.Type.WEAPON:
		var w: Weapon = WeaponRegistry.get_weapon(id)
		return w.weapon_name if w != null else id
	var s: Skill = SkillRegistry.get_skill(id)
	return s.skill_name if s != null else id

func _get_loot_icon(e: LootEntry) -> Texture2D:
	return _icon_for(e.type, e.id)

func _get_display_name(e: LootEntry) -> String:
	return _name_for(e.type, e.id)

func _on_confirm_button_pressed() -> void:
	_on_weapon_given()

func _on_cancel_button_pressed() -> void:
	swap_panel.hide()


func _tint(l: Label, new_val: int, old_val: int, higher_is_better: bool) -> void:
	if new_val == old_val:
		l.remove_theme_color_override("font_color")
		return
	var better: bool = (new_val > old_val) == higher_is_better
	l.add_theme_color_override("font_color", COLOR_BETTER if better else COLOR_WORSE)
#endregion

func open() -> void:
	print("Loot Window opened.")
	show()
	await get_tree().process_frame
	_set_focus_loot()

func close() -> void:
	print("Loot Window closed.")
	_target = null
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
