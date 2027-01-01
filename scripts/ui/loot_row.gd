extends Button
class_name LootRow

@onready var icon_rect: TextureRect = %LootIcon
@onready var name_label: Label = %NameLabel

var entry: LootEntry

func setup(in_entry: LootEntry, display_name: String, icon: Texture2D) -> void:
	entry = in_entry
	icon_rect.texture = icon
	var quantity: String = " x%d" + str(entry.amount) if entry.amount > 1 else ""
	name_label.text = display_name + quantity

func set_resolved() -> void:
	## Gray out handeled loot
	disabled = true
	modulate = Color(0.5, 0.5, 0.5, 1.0)
