@tool
extends Container

@export var content_scale := 1.0:
	set(v):
		content_scale = v
		queue_sort()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_SORT_CHILDREN:
			for child:Control in get_children():
				child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE)
				child.size /= content_scale 
				child.scale = Vector2(content_scale,content_scale)
#Set all variables for all children
#Get Player information
#distribute player information to children
#Have a update for the information
