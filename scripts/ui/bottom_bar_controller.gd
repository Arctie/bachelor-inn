@tool
extends Control
#Naming conventions

#signal action_button_pressed(button)
#the dict that in_game_ui builds and shares
#placeholder for name reference:::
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

#ACTIONS
#name.img (texture2d) -- icon of the ui asset
#name.cost (int) -- cost in AP
#name.amount (int) -- item specific, how many of the consumable item are you holding
#name.selected (bool) -- The current slot is selected and should be highlighted
#name.locked (bool) -- The slot is locked behind level or something
#name.button_prompt (string) -- The button you should press to select that slot ( this is here to be changed in code when the player changes thee
#PLAYER ONLY
#name.img (texture2D) -- player portrait big.
#name.max_ap (int) -- The maximum unlocked action points of the player, (visual max is 7)
#name.ap (int) -- This is the current ap
#name.level (int) -- this is the players current level
#BARS ONLY
#name.max_value (int)
#name.current (int)

#Build character stats in in_game_ui script
@onready var weapon_container: Control = %WeaponContainer
@onready var array_ability_container: Array[Control] = [%AbilityContainer_1, %AbilityContainer_2, %AbilityContainer_3, %AbilityContainer_4]
@onready var array_item_containers: Array[Control] = [%ItemContainer, %ItemContainer2]
@onready var player: Control = %PlayerIcon
@onready var health_bar: Control = %HealthBar
@onready var sanity_bar: Control = %SanityBar

func define_slots() -> void:
	return
func apply_stats(stats: Dictionary) -> void:
	player.img = stats.portrait
	player.max_ap = stats.max_ap
	player.ap = stats.current_ap
	player.level = stats.level
	player.name = stats.name
	
	health_bar.max_value = stats.max_health
	health_bar.current = stats.health
	sanity_bar.max_value = stats.max_sanity
	sanity_bar.current = stats.sanity
	apply_actions(stats.skills, stats.items)
	
func apply_actions(skills: Array[Skill], items: Array[Skill]) -> void:
	return
	
	
#weapon container---
# img 
# cost
# selected
# locked
# prompt

#ability container 
# img 
# cost
# amount
# selected
# locked
# prompt

#item container
# img 
# cost
# amount 
# selected
# locked
# prompt

#Player icon : 
# img
# max ap
# ap
# level
# name
