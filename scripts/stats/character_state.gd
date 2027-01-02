extends Resource
class_name CharacterState
## CharacterSate is pure state information.
## No scene or node access should happen here.

#region enums
enum Faction { PLAYER, ENEMY, NEUTRAL, DIVINE }
enum AIMode { BEHAVIOUR_TREE, MINIMAX }
enum BTProfile { DEFAULT, BRUTE, SNIPER }
enum SanityState { CALM, UNEASY, DISTORTED, OBSESSED, DISSOCIATED }
enum AggroState { FROZEN, PATROL_RANDOM, PATROL_PATH, AGGRESSIVE }
#endregion

#region signals
signal sanity_changed(new_value: int)
signal experience_changed(new_value: int)
signal level_changed(new_level: int)
#endregion

#region variables
@export var weapon: Weapon = null
@export var faction : Faction = Faction.PLAYER
@export var connections : Array[int] = []
@export var grid_position: Vector3i
@export var next_level_experience: int = 1
@export var is_alive: bool = true
@export var is_moved :bool = false
@export var has_preformed_action :bool = false
@export var is_ability_used :bool = false
@export var experience := 0 : set = _set_experience
@export var level := 1
@export var attribute_points_per_level : = 3
@export var unspent_attribute_points : int = 0
@export var hostile_when_attacked: bool = false
@export var is_recruitable: bool = false
var just_teleported: bool = false

# --- ABILITIES & ITEMS ---
@export var skills: Array[Skill] = []
@export var items: Array[Skill] = []
@export var active_effects: Array[Dictionary] = []
@export var skill_cooldowns: Dictionary = {}
@export var item_quantities: Dictionary = {}
const MAX_ABILITY_SLOTS = 4
const MAX_ITEM_SLOTS = 1

# --- AI / BEHAVIOUR TREE ---
@export var ai_mode: AIMode = AIMode.BEHAVIOUR_TREE
@export var bt_profile: BTProfile = BTProfile.DEFAULT
@export var search_depth: int = 2
@export var aggro_state: AggroState = AggroState.FROZEN
@export var aggro_range: int = 6
@export var aggro_group_index: int = 0 
@export var patrol_index: int = 0 # Patrol not implemented, and probably will not be due to game play design
#endregion

#region inferred vars calculated from CharacterData on spawn
@export var max_health : int
@export var max_sanity : int
@export var movement : int
@export var current_health : int
@export var current_sanity : int : set = _set_sanity
@export var current_level : int = 1
@export var stability : int
@export var defense : int
@export var resistance : int
@export var movement_points_remaining : int
@export var base_action_points : int = 1
@export var action_points_remaining : int = 0:
	set(value):
		print("AP ", action_points_remaining, " -> ", value)
		print_stack()
		action_points_remaining = value

var roam_steps: int = 0 # For tracking spell cool downs in Free Roam state
#endregion

#region methods
func is_ally(in_faction: Faction = Faction.PLAYER) -> bool:
	return faction == in_faction;

func is_enemy() -> bool:
	return faction == Faction.ENEMY;

func is_playable() -> bool:
	return faction == Faction.PLAYER;

func is_neutral() -> bool:
	return faction == Faction.NEUTRAL;

func duplicate_data() -> CharacterState:
	return duplicate(true);

func _set_sanity(value: int) -> void:
	current_sanity = clamp(value, 0, max_sanity)
	sanity_changed.emit(current_sanity)

func _set_experience(value: int) -> void:
	experience = max(value, 0)
	if experience >= next_level_experience:
		experience -= next_level_experience
		level += 1
		level_changed.emit(level)
	experience_changed.emit(experience)

func get_sanity_state() -> SanityState:
	var sanity := (float(current_sanity) / max_sanity) * 100.0
	if sanity >= 80:
		return SanityState.CALM
	elif sanity >= 60:
		return SanityState.UNEASY
	elif sanity >= 40:
		return SanityState.DISTORTED
	elif sanity >= 20:
		return SanityState.OBSESSED
	else:
		return SanityState.DISSOCIATED

func apply_skill_effect(skill: Skill) -> void:
	if skill == null:
		return
	var mods: Dictionary = {}
	## TODO: Add Damage Type Icon to Dictionary 
	if skill.effect_mods != null:
		for k:String in skill.effect_mods.keys():
			if k in ["damage", "dot_tick_damage"]:
				continue
			mods[k] = skill.effect_mods[k]
	
	# -- Direct friendly effects
	if skill.duration_turns <= 0 and mods.size() > 0:
		for k: String in mods.keys():
			match k:
				"current_sanity":
					current_sanity = min(current_sanity + int(mods[k]), max_sanity)
				"current_health":
					current_health = min(current_health + int(mods[k]), max_health)
	
	# -- Passive mods effect, if any
	if mods.size() > 0 and skill.duration_turns > 0:
		var effect := {
			"id": skill.skill_id,
			"rounds": int(skill.duration_turns),
			"mods": mods,
			"icon": skill.smallIcon,
			"tooltip" : skill.effect_tooltip
		}
		active_effects.append(effect)
	
	# -- DoT effect if skill have one
	if skill.effect_mods != null and skill.effect_mods.has("dot_tick_damage"):
		var dot := {
			"id": str(skill.skill_id) + "_dot",
			"rounds": int(skill.duration_turns),
			"tick": { "damage": int(skill.effect_mods["dot_tick_damage"]) }
		}

		
		# NOTE: This refreshes DoT duretion. If we want stacking effects instead of refresh duration, uncomment this:
		for i in range(active_effects.size() - 1, -1, -1):
			if active_effects[i].get("id", "") == dot["id"]:
				active_effects.remove_at(i)

		active_effects.append(dot)

func get_effective_movement() -> int:
	var base: int = movement
	var bonus: int = 0
	const K_MOVEMENT: StringName = &"movement"

	for e: Dictionary in active_effects:
		var mods: Dictionary = e.get("mods", {}) as Dictionary
		bonus += int(mods.get(K_MOVEMENT, 0))

	return max(0, base + bonus)

# NOTE: Use signal?
#func apply_damage(amount: int) -> void:
#	amount = int(amount)
#	if amount <= 0:
#		return
#	current_health = max(0, hp - amount)
	# Optional: emit signal / set dead flag / etc.
	# if hp == 0: is_dead = true

func tick_cooldowns() -> void:
	print("Tick cooldowns called.")
	for id: String in skill_cooldowns.keys():
		skill_cooldowns[id] -= 1
		if skill_cooldowns[id] <= 0:
			print("Skill cooldown erased. No id fetched.")
			skill_cooldowns.erase(id)

func clear_cooldowns() -> void:
	skill_cooldowns.clear()
	roam_steps = 0

func tick_effects_end_round(owner: Character) -> void:
## This tics down spells and effects that lasts for more than 1 round.
	for i in range(active_effects.size() - 1, -1, -1):
		var effect: Dictionary = active_effects[i]
		print("Ticking effect: ", effect.get("id", "unknown"), " rounds left: ", effect.get("rounds", 0), " on: ", owner.data.unit_name)

		if effect.has("tick"):
			var tick: Dictionary = effect["tick"]
			if tick.has("damage"):
				owner.apply_damage(int(tick["damage"]), false, null, "DoT")

		effect["rounds"] = int(effect.get("rounds", 0)) - 1
		active_effects[i] = effect

		if int(effect["rounds"]) <= 0:
			active_effects.remove_at(i)
			print("Effect removed: ", effect.get("id", "unknown"))

func add_skill(s: Skill) -> bool:
	if s == null or s.has_quantity:
		return false
	if has_skill_id(skills, s.skill_id):
		return false
	if skills.size() >= MAX_ABILITY_SLOTS:
		return false
	skills.append(s)
	return true

func add_item(s: Skill, amount: int = -1) -> bool:
	if s == null or not s.has_quantity:
		return false
	var qty: int = amount if amount > 0 else s.base_quantity
	for i: int in range(items.size() - 1, -1, -1):
		if int(item_quantities.get(items[i].skill_id, 0)) <= 0:
			item_quantities.erase(items[i].skill_id)
			items.remove_at(i)
	if has_skill_id(items, s.skill_id):
		item_quantities[s.skill_id] = int(item_quantities.get(s.skill_id, 0)) + qty
		return true
	if items.size() >= MAX_ITEM_SLOTS:
		return false
	items.append(s)
	item_quantities[s.skill_id] = qty
	return true

func has_skill_id(list: Array[Skill], id: String) -> bool:
	for s: Skill in list:
		if s != null and s.skill_id == id:
			return true
	return false

func replace_skill(index: int, s: Skill) -> Skill:
	if s == null or s.has_quantity or index < 0 or index >= skills.size():
		return null
	if has_skill_id(skills, s.skill_id):
		return null
	var old: Skill = skills[index]
	skills[index] = s
	return old

func replace_item(index: int, s: Skill, amount: int = -1) -> Skill:
	if s == null or not s.has_quantity or index < 0 or index >= items.size():
		return null
	var old: Skill = items[index]
	item_quantities.erase(old.skill_id)
	items[index] = s
	item_quantities[s.skill_id] = amount if amount > 0 else s.base_quantity
	return old

static func make_active_effect(skill: Skill, caster: Object) -> Dictionary:
	return {
		"skill": skill,
		"skill_id": skill.skill_id,
		"caster": caster, # can be Character, CharacterState, etc.
		"caster_instance_id": caster.get_instance_id() if caster else 0,
		"remaining_turns": skill.duration_turns,
		"mods": skill.effect_mods.duplicate(true) # deep copy
	}

func save() -> Dictionary:
	# Convert Skill resources -> Array[String] for JSON
	#var ids: Array[String] = []
	#for s: Skill in skills:
		#if s == null:
			#continue
		#if s.skill_id == "":
			#continue
		#ids.append(s.skill_id)
	
	return {
		"faction": faction,
		"grid_position": [grid_position.x, grid_position.y, grid_position.z],
		"is_alive": is_alive,
		"is_moved": is_moved,
		"experience": experience,
		"level": level,
		"current_health": current_health,
		"current_sanity": current_sanity,
		"weapon_id": weapon.weapon_id,
		"skill_ids" : _skill_ids(skills),
		"item_ids" : _skill_ids(items),
		"item_quantities": item_quantities
	}
func _skill_ids(list: Array[Skill]) -> Array[String]:
	var ids: Array[String] = []
	for s: Skill in list:
		if s == null or s.skill_id == "":
			continue
		ids.append(s.skill_id)
	return ids
#endregion
