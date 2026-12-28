extends Control
class_name Ribbon

signal skill_pressed(skill: Skill)
signal roam_attack_pressed

@onready var skills: HBoxContainer = %Skills
@onready var roaming_attack_button: TextureButton = $NinePatchRect/Skills/RoamingAttackButton
var show_button_six: bool = false
var _skill_buttons: Array[TextureButton] = []

func _ready() -> void:
	Main.level.ability_used.connect(_on_ability_used)
	_skill_buttons = _collect_buttons(skills)
	_connect_group(_skill_buttons, _on_skill_button_pressed)
	#_debug_print_buttons()
	var attack: Skill = SkillRegistry.get_skill("basic_attack")
	roaming_attack_button.set_meta("skill", attack)
	roaming_attack_button.texture_normal = attack.icon
	roaming_attack_button.tooltip_text = "%s\n%s" % [attack.skill_name, attack.tooltip]
	roaming_attack_button.pressed.connect(trigger_roaming_attack)
	set_skills([], [])
	
func set_skills(in_skills: Array[Skill], in_items: Array[Skill]) -> void:
	var unit: Character = Main.level.selected_unit
	for i: int in CharacterState.MAX_ABILITY_SLOTS:
		var s: Skill = null
		if i < in_skills.size():
			s = in_skills[i]
		_apply_skill_to_button(_skill_buttons[i], s, unit)
	var item: Skill = null
	if not in_items.is_empty():
		item = in_items[0]
	_apply_skill_to_button(_skill_buttons[CharacterState.MAX_ABILITY_SLOTS], item, unit)

func _apply_skill_to_button(b: TextureButton, s: Skill, unit: Character) -> void:
	if s == null:
		b.hide()
		b.disabled = true
		b.texture_normal = null
		b.tooltip_text = ""
		b.set_meta("skill", null)
		return
	b.show()
	b.texture_normal = s.icon
	b.tooltip_text = "%s\n%s" % [s.skill_name, s.tooltip]
	b.set_meta("skill", s)
	var should_gray: bool = false
	if unit != null:
		var cur: LevelState = Main.level.state_machine.current
		var in_roam: bool = cur is StateFreeRoaming or cur is StateFreeRoamAnimating
		var no_qty: bool = s.has_quantity and unit.state.item_quantities.get(s.skill_id, 0) <= 0
		var no_ap: bool = s.uses_action and not in_roam and unit.state.action_points_remaining <= 0
		var on_cooldown: bool = unit.state.skill_cooldowns.get(s.skill_id, 0) > 0
		should_gray = no_qty or no_ap or on_cooldown
	b.disabled = should_gray
	b.modulate = Color(0.4, 0.4, 0.4, 1.0) if should_gray else Color(1, 1, 1, 1)

#func set_skills(in_skills: Array[Skill]) -> void:
	##gray_out_abilities_used(false)
	## Set ability six as default
	#for i in range(_skill_buttons.size() -1):
		#var b: TextureButton = _skill_buttons[i]
		#if i < in_skills.size() and in_skills[i] != null:
			#var s: Skill = in_skills[i]
			#b.show()
			#b.disabled = false
			#b.texture_normal = s.icon
			#b.tooltip_text = "%s\n%s" % [s.skill_name, s.tooltip]
			#b.set_meta("skill", s)
			## Disable if out of uses
			#var unit: Character = Main.level.selected_unit
			#if unit != null:
				#var cur: LevelState = Main.level.state_machine.current
				#var in_roam: bool = cur is StateFreeRoaming or cur is StateFreeRoamAnimating
				#var no_qty: bool = s.has_quantity and unit.state.item_quantities.get(s.skill_id, 0) <= 0
				#var no_ap: bool = s.uses_action and not in_roam and unit.state.action_points_remaining <= 0
				#var on_cooldown: bool = unit.state.skill_cooldowns.get(s.skill_id, 0) > 0
				#var should_gray: bool = no_qty or no_ap or on_cooldown
				#b.disabled = should_gray
				#b.modulate = Color(0.4, 0.4, 0.4, 1.0) if should_gray else Color(1, 1, 1, 1)
			#else:
				#b.disabled = false
				#b.modulate = Color(1, 1, 1, 1)
		#else:
			#b.hide()
			#b.disabled = true
			#b.texture_normal = null
			#b.tooltip_text = ""
			#b.set_meta("skill", null)

func _collect_buttons(bar: HBoxContainer) -> Array[TextureButton]:
	var out: Array[TextureButton] = []
	for child in bar.get_children():
		var b := child as TextureButton
		if b:
			out.append(b)
	return out

func _connect_group(buttons: Array[TextureButton], handler: Callable) -> void:
	for b in buttons	:
		if not b.pressed.is_connected(handler):
			b.pressed.connect(handler.bind(b))

func _on_skill_button_pressed(button: TextureButton) -> void:
	if Main.level.is_choosing_skill_attack_origin:
		return
	if Main.level.is_choosing_skill_target:
		return
	var s: Skill = button.get_meta("skill") as Skill
	if s != null:
		skill_pressed.emit(s)

func _on_ability_used() -> void:
	#useless now
	print("_on_ability_used() called, but it does nothing.")
	pass

## TODO: Fix? Faied attempt to gray out ability buttons after use
func gray_out_abilities_used(used: bool) -> void:
	for b in _skill_buttons:
		b.disabled = used
		b.modulate = Color(0.4, 0.4, 0.4, 1.0) if used else Color(1, 1, 1, 1)

func trigger_skill_by_index(index: int) -> void:
	if index < 0 or index >= _skill_buttons.size():
		return
	## TODO: replace show_button_six check with state machine state check?
	if index == 5 and show_button_six == false:
		return
	var button := _skill_buttons[index]
	if button.disabled or not button.visible:
		return
	var s: Skill = button.get_meta("skill") as Skill
	if s != null:
		skill_pressed.emit(s)

func set_roaming_attack_visible(on: bool) -> void:
	if on:
		roaming_attack_button.show()
	else:
		roaming_attack_button.hide()

func trigger_roaming_attack() -> void:
	if not roaming_attack_button.visible or roaming_attack_button.disabled:
		return
	roam_attack_pressed.emit()

func _debug_print_buttons() -> void:
	print("=== Ribbon Debug ===")
	print("Skills buttons found:", _skill_buttons.size())
	for i in range(_skill_buttons.size()):
		print("  Skill slot", i, "->", _skill_buttons[i].name)
	if _skill_buttons.size() != 5:
		push_warning("Expected 5 skill buttons but found %d" % _skill_buttons.size())
	print("====================")
