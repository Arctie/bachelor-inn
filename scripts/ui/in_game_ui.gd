extends Control
class_name ui_controller

const RIBBON: PackedScene = preload("res://scenes/userinterface/Level/ribbon.tscn");
@onready var CharacterPreviewScene: PackedScene = preload("res://scenes/userinterface/Level/CharacterPreview.tscn") ## TODO: Change to const, from @onready
@onready var preview_container := %Characters_VBOX
@onready var PlayerContainer := %Players
@onready var EnemyContainer := %Enemies
@onready var EntityIcon: PackedScene = preload("res://scenes/userinterface/Level/Entity_Bar_Player_Characters.tscn") ## TODO: Change to const, from @onready

@onready var player_stats: PlayerStatsUI = %Player_Stats
@onready var enemy_stats: EnemyStatsUI = %Enemy_Stats
var previews: Dictionary[Character, TB_Entity_Controller] = {}
@onready var ribbon: Ribbon = %Ribbon
@onready var objective_label: Label = $ObjectiveLabel
var mission_text: String = ""
@onready var divine_resource_container: VBoxContainer = $DivineResource/DivineResourceContainer
@onready var current_value_divine_visual: ColorRect = $DivineResource/CurrentValueDivine
@onready var divine_power_current_value_text: Label = $DivineResource/DivinePowerCurrentValueLabel
@onready var end_turn_button: Button = %End_Turn_Button
var _is_hidden: bool = false

#build all stats into a dictionary for use in the sub UI items
func build_character_stats(character: Character) -> Dictionary:
	return {
		"portrait": character.portrait,
		"portrait_big": character.portrait_big,
		"name": character.data.unit_name,

		"health": character.state.current_health,
		"max_health": character.state.max_health,
		"sanity": character.state.current_sanity,
		"max_sanity": character.state.max_sanity,
		"max_ap": character.state.base_action_points,
		"current_ap": character.state.action_points_remaining,
		
		"strength": character.data.strength,
		"mind": character.data.mind,
		"speed": character.data.speed,
		"focus": character.data.focus,
		"endurance": character.data.endurance,
		
		"skills": character.state.skills,
		"items": character.state.items,
		
		#"level": character.state.current_level,
		"level": character.state.level,
		"type": "%s %s" % [
			CharacterData.Speciality.keys()[character.data.speciality],
			CharacterData.Personality.keys()[character.data.personality]
		]
	}

func build_enemy_Stats(character: Character) -> Dictionary:
	return {
		"portrait": character.portrait,
		"name": character.data.unit_name,
		"health": character.state.current_health,
		"max_health": character.state.max_health,
	}

func _ready() -> void:
	add_to_group("ui_controller")

func _clear_previews() -> void:
	print("cleared previews")
	for p: CharacterPreview in previews.values():
		if p == null:
			continue
		if not is_instance_valid(p):
			continue
		p.queue_free()
	previews.clear()

	for child in preview_container.get_children():
		child.queue_free()

func _on_preview_selected(character: Character) -> void:
	var level := get_tree().get_first_node_in_group("level")
	if level:
		if character.state.faction == CharacterState.Faction.PLAYER:
			level.try_select_unit(character) 
			ribbon.show()
			ribbon.set_skills(character.state.skills, character.state.items)
		else:
			return

func _connect_to_level(level: Node) -> void:
	if level == null:
		push_error("UIController: Level not found in group 'level'")
		print("UIController: Level not found in group 'level'")
		return
	print("ui connected to level")
	_clear_previews()
	level.character_selected.connect(_on_character_selected)
	level.character_deselected.connect(_on_character_deselected)
	level.character_stats_changed.connect(_on_character_stats_changed)
	level.party_updated.connect(_on_party_updated)
	level.enemy_selected.connect(_on_enemy_selected)
	ribbon.skill_pressed.connect(level._on_ribbon_skill_pressed)
	ribbon.roam_attack_pressed.connect(level._on_roam_attack_pressed)
	#level.enemy_deselected.connect(_on_enemy_deselected)
	_on_party_updated(level.characters)
	_update_objective_label()
	ribbon.hide()
	Main.divine.divine_resource_changed.connect(_on_divine_resource_changed)
	update_divine_resource_gui()
	if level.selected_unit != null and is_instance_valid(level.selected_unit) and level.state_machine != null and level.state_machine.current != null:
		_on_character_selected(level.selected_unit)

func _update_objective_label() -> void:
	var objectives := get_tree().get_nodes_in_group("objectives")
	if objectives == null:
		objective_label.text = ""
		return
	#var lines: Array[String] =[]
	for o in objectives:
		var prefix: String = " - V" if o.is_complete else ""
		#lines.append(prefix + o.display_text)
		objective_label.text = ("Objective: " + o.display_text + prefix)

#adds character preview scene to Vbox
func add_character_preview(character: Character) -> void:
	if previews.has(character):
		return
	if character.state.faction == CharacterState.Faction.ENEMY:
		return
		
	var preview := CharacterPreviewScene.instantiate()
	preview_container.add_child(preview)
	preview.preview_selected.connect(_on_preview_selected)
	
	preview.call_deferred(
		"apply_stats",
		build_character_stats(character),
		character
	)
	
	previews[character] = preview

func fill_Topbar(character: Character) -> void:
	#if Main.level.state_machine.current_state
	if previews.has(character):
		return
		
	var faction := character.state.faction
	var Target_Container: Control
	if faction == CharacterState.Faction.ENEMY and character.state.aggro_state == CharacterState.AggroState.AGGRESSIVE:
		Target_Container = EnemyContainer
		print("fill_Topbar: ", character.data.unit_name, " faction ", character.state.faction, " aggro ", character.state.aggro_state, " has icon: ", previews.has(character))
	elif faction == CharacterState.Faction.PLAYER:
		Target_Container = PlayerContainer
	else:
		return
		
	var entity_preview := EntityIcon.instantiate()
	previews[character] = entity_preview
	Target_Container.add_child(entity_preview)
	
	if entity_preview.has_signal("preview_selected"):
		entity_preview.preview_selected.connect(_on_preview_selected)
	
	if entity_preview.has_method("apply_stats"):
		var stats_data := build_character_stats(character) if faction == CharacterState.Faction.PLAYER else build_enemy_Stats(character)
		entity_preview.call_deferred(
			"apply_stats",
			stats_data,
			character
		)
	
	_refresh_topbar_layout()

func _refresh_topbar_layout() -> void:
	var count: int = 0
	for child: Node in EnemyContainer.get_children():
		if not child.is_queued_for_deletion():
			count += 1
	EnemyContainer.get_parent().visible = count > 0

func _on_character_selected(character: Character) -> void:
	if character == null or not is_instance_valid(character):
		return
	if character.state.faction == CharacterState.Faction.ENEMY:
		_on_enemy_selected(character)
		return
	
	player_stats.apply_stats(build_character_stats(character))
	player_stats.show()
	#print("DEBUG SELECT:",character.data.unit_name, "effects", character.state.active_effects)
	ribbon.show()
	ribbon.set_skills(character.state.skills, character.state.items)
	print("Selected Character passed in: ", character)
	print("Total previews tracked: ", previews.size())
	
	#print("DEBUG SELECT:", character.data.unit_name, "skills:", character.state.skills.size())
	for c: Variant in previews.keys():
		##This is a quickfix, instead the character should be removed from the dictionary when its 
		##corresponding character dies
		if not is_instance_valid(c):
			previews.erase(c)
			continue;
		var entity_ui: TB_Entity_Controller = previews[c]
		if is_instance_valid(entity_ui):
			entity_ui.is_selected = (c == character)

func _on_enemy_selected(enemy: Character) -> void:
	enemy_stats.apply_stats(build_enemy_Stats(enemy), enemy)
	enemy_stats.show()
	#print("a enemy has been selected")

func _on_character_deselected() -> void:
	#player_stats.hide()
	ribbon.hide()

	for entity_ui: TB_Entity_Controller in previews.values():
		if is_instance_valid(entity_ui):
			entity_ui.is_selected = false

func _on_character_stats_changed(character: Character) -> void:
	if character == null or not is_instance_valid(character):
		return
	if not character.state.is_alive:
		if character.state.faction == CharacterState.Faction.ENEMY:
			remove_character_preview(character)
		return
	var is_player: bool = character.state.faction == CharacterState.Faction.PLAYER
	
	if previews.has(character):
		var entity_ui: TB_Entity_Controller = previews[character]
		if is_instance_valid(entity_ui):
			var stats: Dictionary = build_character_stats(character) if is_player else build_enemy_Stats(character)
			entity_ui.apply_stats(stats, character)
	if is_player:
		if player_stats.visible and character == Main.level.selected_unit:
			player_stats.apply_stats(build_character_stats(character))
	elif enemy_stats.visible and enemy_stats.current_enemy == character:
		enemy_stats.apply_stats(build_enemy_Stats(character), character)
	
	if character == Main.level.selected_unit:
		ribbon.set_skills(character.state.skills, character.state.items)
		
	#if !character.state.is_alive \
	#or character.state.faction != CharacterState.Faction.PLAYER:
		##remove_character_preview(character)
		#return
	#
	#if previews.has(character):
		#previews[character].apply_stats(build_character_stats(character), character)
	#
	#if player_stats.visible:
		#player_stats.apply_stats(build_character_stats(character))
	#
	#if enemy_stats.visible and character.state.faction == CharacterState.Faction.ENEMY:
		#enemy_stats.apply_stats(build_enemy_Stats(character), character)
		#
	##for preview: CharacterPreview in previews.values():
		##preview.update_effects_ui(character)
	#
	#if character == Main.level.selected_unit:
		#ribbon.set_skills(character.state.skills, character.state.items)

func _on_party_updated(characters: Array[Character]) -> void:
	###print("UI party_updated count:", characters.size())
	#for character in characters:
		###If statement in case an enemy dies during playtie, which then makes them null.
		###Instead we should be moving the null value out of the array.
		#if (character == null) :
			#continue;
		#if character.state.faction != CharacterState.Faction.PLAYER:
			#continue
		#add_character_preview(character)
	#for c: Character in previews.keys():
		#if not characters.has(c):
			#remove_character_preview(c)
	print("_on_party_updated: ", characters.size())
	for character in characters:
		if (character == null) :
			continue;
		fill_Topbar(character)

func remove_character_preview(character: Character) -> void:
	if not previews.has(character):
		return
	var entity_ui: TB_Entity_Controller = previews[character]
	previews.erase(character)
	if is_instance_valid(entity_ui):
		entity_ui.queue_free()
	_refresh_topbar_layout()

func clear_dead_previews() -> void:
	for c: Variant in previews.keys():
		if not is_instance_valid(c) or not c.state.is_alive:
			var entity_ui: Variant = previews[c]
			if is_instance_valid(entity_ui):
				entity_ui.queue_free()
			previews.erase(c)
	_refresh_topbar_layout()

func _on_end_turn_button_pressed() -> void:
	if not Main.level.is_player_turn and not Main.level.is_divine_turn:
		return
	if Main.level.state_machine.current is StateAnimating:
		return
	if Main.level.is_divine_turn:
		Main.level.is_divine_turn = false
		var ui := Main.level.get_tree().get_first_node_in_group("ui_controller")
		if ui:
			ui.show_player_ui()
			ui.hide_divine_ui()
		if Main.level.try_return_to_roaming():
			return
		Main.level.state_machine.transition_to(StateTurnTransition.new(true))
		return
	
	Main.level._clear_selection()
	Main.level.end_player_turn()
	print("'End turn' button pressed")
	
func _on_divine_resource_changed(_new_value: int, _cap: int) -> void:
	update_divine_resource_gui()
	
func update_divine_resource_gui() -> void:
	var current: int = Main.divine.divine_resource
	var cap: int = Main.divine.divine_resource_cap
	var percent: float
	if cap > 0:
		percent = float(current) / float(cap) ## TODO: Add guard if cap == 0
	else:
		percent = float(current) / 100
	
	#current_value_divine_visual.custom_minimum_size.y = 200.0 * percent ## 200 is the current height of the colorrect
	current_value_divine_visual.scale.y = percent
	divine_power_current_value_text.text = str(current, " / ", cap)

func _hide_ui(is_hidden: bool) -> void:
	if not is_hidden: 
		_is_hidden = true
		if is_instance_valid(self):
			self.hide() 
	else:
		_is_hidden = false
		if is_instance_valid(self):
			self.show()

func _show_ui() -> void:
	self.show()

func show_divine_ui() -> void:
	divine_resource_container.show()
	current_value_divine_visual.show()
	divine_power_current_value_text.show()

func hide_divine_ui() -> void:
	divine_resource_container.hide()
	current_value_divine_visual.hide()
	divine_power_current_value_text.hide()

func show_player_ui() -> void:
	player_stats.show()
	preview_container.show()

func hide_player_ui() -> void:
	player_stats.hide()
	enemy_stats.hide()
	preview_container.hide()

func show_end_turn_button() -> void:
	end_turn_button.show()
	end_turn_button.disabled = false

func hide_end_turn_button() -> void:
	end_turn_button.hide()
	end_turn_button.disabled = true
