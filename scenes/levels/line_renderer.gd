extends MeshInstance3D

@export var thickness: float = 1
@export var points: int = 3
@export var height: float = 3

func _draw_line_between(pos1: Vector3, pos2: Vector3) -> void:
	
	visible = true
	
	#calc line
	var trail: Vector3 = pos2 - pos1
	var direction: Vector3 = trail.normalized()
	var distance: float = trail.length()
	var dir90: Vector3 = direction.rotated(Vector3.UP, TAU/4)
	#Curve
	var p1: Vector3 = pos1.lerp(pos2, 0.5) + Vector3(0.0, height, 0.0)
	var width: Vector3 = thickness * dir90
		
	#Mesh and failsafe :D
	if mesh == null:
		mesh = ImmediateMesh.new()
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	
	#Calculates the curve between 2 pos's
	for i in range(0, points + 1):
		var x: float = float(i) / float(points)
		var inv_x: float = 1.0 - x
		var d: Vector3 = (inv_x * inv_x) * pos1 + (2.0 * inv_x * x) * p1 + (x * x) * pos2 - pos1
		
		mesh.surface_set_normal(Vector3.UP)
		mesh.surface_set_uv(Vector2(1.0, x))
		mesh.surface_add_vertex(pos1 + d - width)
		
		mesh.surface_set_normal(Vector3.UP)
		mesh.surface_set_uv(Vector2(0.0, x))
		mesh.surface_add_vertex(pos1 + d + width)
		mesh.surface_end()


func _clear_line() -> void:
	visible = false
