extends PopupBase
class_name ChestLootWindow

signal entry_selected(entry: LootEntry)
signal name_selected(c: Character)

enum SlotAction { NONE, ADD, REPLACE, KNOWN }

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
@onready var close_button: Button = %CloseButton
var _pending_slot : int = -1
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
			b.add_theme_color_override("font_disabled_color", Color(0.8, 0.8, 0.8))

func _update_slot_buttons(c: Character, t: LootEntry) -> void:
	if t == null:
		return
	var slots: Array[Node] = ability_bar.get_children()
	for i: int in slots.size():
		var b: Button = slots[i].find_child("AddButton", true, false) as Button
		if b == null:
			continue
		var action: SlotAction = _slot_action(c, t, i)
		b.visible = action != SlotAction.NONE
		#b.disabled = action == SlotAction.KNOWN #"Replace" if action == SlotAction.REPLACE else "Add"
		#print("slot ", i, " action=", action, " text=", b.text, " visible=", b.visible)
		match action:
			SlotAction.REPLACE:
				b.text = "Replace"
			SlotAction.KNOWN:
				b.text = "Already\nknown"
			_:
				b.text = "Add"
		print("slot ", i, " action=", action, " text=", b.text, " visible=", b.visible)
		
func _give_loot(entry: LootEntry, unit: Character) -> void:
	entry.resolved = true
	entry.taken = true
	_selected_loot = null
	_rebuild_loot_list()
	_show_character_panel(unit)
	#
	#if _entries.all(func(e: LootEntry) -> bool: return e.resolved):
		#closed.emit("done")
	#else:
		#_rebuild_loot_list()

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
	else:
		#name_panel.hide()
		_lock_char_panel()
		close_button.grab_focus()

func _lock_char_panel() -> void:
	#sets focus on the "close" button in the window
	_set_enabled(weapon_button, false)
	for node: Node in ability_bar.get_children():
		var slot: Container = node as Container
		if slot == null:
			continue
		slot.modulate = COLOR_GRAY
		var b: Button = slot.find_child("AddButton", true, false) as Button
		if b != null:
			b.visible = false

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
	#print("Selected loot entry: ", entry.id)
	entry_selected.emit(entry)
	_selected_loot = entry
	if _target != null:
		_update_slot_buttons(_target, entry)
	_highlight_matching_type(_selected_loot)
	_open_name_list()
#endregion

#region Name List
func _on_name_pressed(c: Character) -> void:
	#print("Pressed ", c.data.unit_name)
	_target = c
	name_selected.emit(c)
	_highlight_matching_type(_selected_loot)

func _open_name_list() -> void:
	for child: Node in unit_list.get_children():
		unit_list.remove_child(child)
		child.queue_free()
	var start_unit: Character = _target if _target != null else Main.level.selected_unit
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

#func _open_character_panel() -> void:
	#print("Called Open Character Panel")
	#character_panel.show()

func _on_name_focused(c: Character) -> void:
	#print("Focused: ", c.data.unit_name)
	_target = c
	_show_character_panel(c)
#endregion

#region Char Panel
func _show_character_panel(c: Character) -> void:
	_clear_panel()
	_fill_action_bar(c)
	_set_wep_slot(c)
	_update_char_panel(c)
	_highlight_matching_type(_selected_loot)
	_update_slot_buttons(c, _selected_loot)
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
	#print("AbilityBar children: ", slots.size(), " | unit: ", c.data.unit_name, " skills: ", c.state.skills.size())
	for i: int in mini(MAX_SLOTS, slots.size()):
		var slot: Control = slots[i] as Control
		var icon: TextureRect = slot.find_child("Icon", true, false)
		var quantity: Label = slot.find_child("Quantity", true, false)
		print("  slot ", i, ": ", slot.name, " icon=", icon, " qty=", quantity)
		if icon == null:
			push_error("Slot %d missing Icon or Quantity child: %s" % [i, slot.name])
			continue
		var s: Skill = _slot_skill(c, i)
		if s != null:
			icon.texture = s.icon
			slot.tooltip_text = "%s\n%s" % [s.skill_name, s.tooltip]
			if quantity != null:
				quantity.visible = s.has_quantity
				quantity.text = "x%d" % int(c.state.item_quantities.get(s.skill_id, 0))
				print("slot ", i, " ", s.skill_id, " qty=", c.state.item_quantities.get(s.skill_id, 0), " label=", quantity)
		else:
			icon.texture = null
			slot.tooltip_text = ""
			if quantity != null:
				quantity.visible = false

func _slot_skill(c: Character, slot: int) -> Skill:
	var n: int = CharacterState.MAX_ABILITY_SLOTS
	if slot < n:
		if slot < c.state.skills.size():
			return c.state.skills[slot]
		return null
	var j: int = slot - n
	if j < c.state.items.size():
		return c.state.items[j]
	return null

func _slot_action(c: Character, t: LootEntry, slot: int) -> SlotAction:
	if t.type == LootEntry.Type.WEAPON:
		return SlotAction.NONE
	var is_item_slot: bool = slot >= CharacterState.MAX_ABILITY_SLOTS
	if is_item_slot != (t.type == LootEntry.Type.ITEM):
		return SlotAction.NONE
	var loot_skill: Skill = SkillRegistry.get_skill(t.id)
	if loot_skill == null:
		return SlotAction.NONE
	var current: Skill = _slot_skill(c, slot)
	if not is_item_slot and c.state.has_skill_id(c.state.skills, t.id):
		if current != null and current.skill_id == t.id:
			return SlotAction.KNOWN
		return SlotAction.NONE
	if current != null and is_item_slot and int(c.state.item_quantities.get(current.skill_id, 0)) <= 0:
		current = null
	if current == null:
		return SlotAction.ADD
	if current.skill_id == loot_skill.skill_id:
		return SlotAction.ADD
	return SlotAction.REPLACE

func _set_wep_slot(c: Character) -> void:
	var w: Weapon = c.state.weapon
	if w == null:
		w = WeaponRegistry.get_weapon("unarmed")
	if w == null:
		weapon_texture.texture = null
		weapon_name.text = "Unarmed"
		weapon_stats_label.text = ""
		return
	weapon_texture.texture = w.weapon_icon
	weapon_name.text = w.weapon_name
	weapon_stats_label.text = " %d\n %d\n %d\n %d\n" % [
		w.damage_modifier,
		w.min_range,
		w.max_range,
		w.weapon_critical,
	]

func _highlight_matching_type(t: LootEntry) -> void:
	if t == null:
		return
	var is_weapon: bool = t.type == LootEntry.Type.WEAPON
	_set_enabled(weapon_button, is_weapon)
	var is_item: bool = t.type == LootEntry.Type.ITEM
	var slots: Array[Node] = ability_bar.get_children()
	for i: int in slots.size():
		var slot: Container = slots[i] as Container
		if slot == null:
			continue
		var is_item_slot: bool = i >= CharacterState.MAX_ABILITY_SLOTS
		var slot_matches: bool = not is_weapon and (is_item == is_item_slot)
		slot.modulate = Color.WHITE if slot_matches else COLOR_GRAY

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
	if _selected_loot == null or _target == null:
		return
	var s: Skill = SkillRegistry.get_skill(_selected_loot.id)
	if s == null:
		return
	var is_item: bool = _selected_loot.type == LootEntry.Type.ITEM
	match _slot_action(_target, _selected_loot, slot):
		SlotAction.ADD:
			var ok: bool = false
			if is_item:
				ok = _target.state.add_item(s, _selected_loot.amount)
				print(_target.data.unit_name, " ", _target.state.item_quantities)
			else:
				ok = _target.state.add_skill(s)
			if ok:
				_give_loot(_selected_loot, _target)
		SlotAction.REPLACE:
			_pending_slot = slot
			_open_skill_swap_panel(_slot_skill(_target, slot), s)
		SlotAction.NONE, SlotAction.KNOWN:
			pass

func _open_skill_swap_panel(current: Skill, incoming: Skill) -> void:
	var cur_qty: int = -1
	if current.has_quantity:
		cur_qty = int(_target.state.item_quantities.get(current.skill_id, 0))
	var new_qty: int = -1
	if incoming.has_quantity:
		new_qty = _selected_loot.amount if _selected_loot.amount > 0 else incoming.base_quantity
	_fill_swap_box(current_stats, current, cur_qty)
	_fill_swap_box(new_stats, incoming, new_qty)
	swap_panel.show()
	await get_tree().process_frame
	confirm_button.grab_focus()

func _fill_swap_box(box: VBoxContainer, s: Skill, qty: int) -> void:
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()
	var icon: TextureRect = TextureRect.new()
	icon.texture = s.icon
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(icon)
	var title: Label = Label.new()
	title.text = s.skill_name if qty < 0 else "%s x%d" % [s.skill_name, qty]
	box.add_child(title)
	var desc: Label = Label.new()
	desc.text = s.tooltip
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(200, 0)
	box.add_child(desc)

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
		_open_swap_panel(current_wep, new_wep)
		#_open_swap_panel(LootEntry.Type.WEAPON, current_wep.weapon_id, LootEntry.Type.WEAPON, _selected_loot.id)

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

func _clear_panel() -> void:
	portrait.texture = null
#endregion

#region Swap Panel
func _open_swap_panel(current: Weapon, incoming: Weapon) -> void:
	var cur_vals: Array[int] = [current.damage_modifier, current.min_range, current.max_range, current.weapon_critical]
	var new_vals: Array[int] = [incoming.damage_modifier, incoming.min_range, incoming.max_range, incoming.weapon_critical]
	var boxes: Array[VBoxContainer] = [current_stats, new_stats]
	var weapons: Array[Weapon] = [current, incoming]
	for side: int in 2:
		var box: VBoxContainer = boxes[side]
		var w: Weapon = weapons[side]
		for child: Node in box.get_children():
			box.remove_child(child)
			child.queue_free()
		var icon: TextureRect = TextureRect.new()
		icon.texture = w.weapon_icon
		icon.custom_minimum_size = Vector2(64, 64)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(icon)
		var title: Label = Label.new()
		title.text = w.weapon_name
		box.add_child(title)
		var vals: Array[int] = cur_vals if side == 0 else new_vals
		for i: int in vals.size():
			var l: Label = Label.new()
			l.text = "%s: %d" % [WEAPON_STAT_NAMES[i], vals[i]]
			if side == 1:
				_tint(l, new_vals[i], cur_vals[i], WEAPON_HIGHER_IS_BETTER[i])
			box.add_child(l)
	swap_panel.show()
	await get_tree().process_frame
	confirm_button.grab_focus()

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
	swap_panel.hide()
	if _selected_loot == null:
		return
	if _selected_loot.type == LootEntry.Type.WEAPON:
		var w: Weapon = WeaponRegistry.get_weapon(_selected_loot.id)
		if w != null:
			_equip_weapon(w)
	else:
		_confirm_skill_replace()

func _on_cancel_button_pressed() -> void:
	swap_panel.hide()
	if _selected_loot != null and _selected_loot.type != LootEntry.Type.WEAPON and _pending_slot >= 0:
		var b: Button = ability_bar.get_child(_pending_slot).find_child("AddButton", true, false) as Button
		if b != null:
			b.grab_focus()
	else:
		weapon_button.grab_focus()
	_pending_slot = -1

func _confirm_skill_replace() -> void:
	if _selected_loot == null or _target == null or _pending_slot < 0:
		return
	var s: Skill = SkillRegistry.get_skill(_selected_loot.id)
	var old: Skill = _slot_skill(_target, _pending_slot)
	if s == null or old == null:
		return
	var is_item: bool = _selected_loot.type == LootEntry.Type.ITEM
	var old_qty: int = int(_target.state.item_quantities.get(old.skill_id, 0))
	var replaced: Skill = null
	if is_item:
		replaced = _target.state.replace_item(_pending_slot - CharacterState.MAX_ABILITY_SLOTS, s, _selected_loot.amount)
	else:
		replaced = _target.state.replace_skill(_pending_slot, s)
	if replaced == null:
		return
	var back: LootEntry = LootEntry.new()
	back.type = LootEntry.Type.ITEM if is_item else LootEntry.Type.SKILL
	back.id = replaced.skill_id
	back.amount = old_qty if is_item and old_qty > 0 else 1
	_entries.append(back)
	_pending_slot = -1
	_give_loot(_selected_loot, _target)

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

func _on_leave_button_pressed() -> void:
	closed.emit("leave")

func _on_close_button_pressed() -> void:
	closed.emit("leave")

## Needs to:
# show window
# populate loot window with icon, name and description
# populate name list
# show character window with all inventory and stats
# 
# hold focus on item when clicked
# swap inventory for said char
