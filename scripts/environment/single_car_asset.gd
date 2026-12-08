extends Node3D
class_name SingleCarAsset
## Extracts one actual vehicle mesh from the bundled two-car FBX, leaving the source untouched.

const SOURCE_SCENE: PackedScene = preload("res://assets/Car_Free_01/Car_Free_01/Car_Free_01.fbx")
const CAR_PAINT: StandardMaterial3D = preload("res://materials/car_paint.tres")

@export_range(0.1, 2.0, 0.01) var model_scale := 0.5

func _ready() -> void:
	var source_root := SOURCE_SCENE.instantiate()
	add_child(source_root)
	var source_car := source_root.get_node_or_null("Car_free_01_1") as MeshInstance3D
	if source_car == null or source_car.mesh == null:
		push_error("SingleCarAsset: expected Car_free_01_1 mesh was not found in the source FBX")
		source_root.queue_free()
		return
	var local_bounds := _transformed_bounds(source_car.mesh.get_aabb(), source_car.transform)
	var visual_root := Node3D.new()
	visual_root.name = "NormalizedVisual"
	visual_root.scale = Vector3.ONE * model_scale
	visual_root.position = Vector3(-local_bounds.get_center().x, -local_bounds.position.y, -local_bounds.get_center().z) * model_scale
	add_child(visual_root)
	var car_mesh := MeshInstance3D.new()
	car_mesh.name = "CarBodyAndWheels"
	car_mesh.mesh = source_car.mesh
	car_mesh.transform = source_car.transform
	car_mesh.material_override = CAR_PAINT
	visual_root.add_child(car_mesh)
	_add_collision(local_bounds.size * model_scale)
	source_root.queue_free()

func _add_collision(dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "CarCollision"
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(dimensions.x * 0.9, dimensions.y * 0.82, dimensions.z * 0.9)
	collision.shape = shape
	collision.position.y = shape.size.y * 0.5
	body.add_child(collision)
	add_child(body)

func _transformed_bounds(bounds: AABB, transform: Transform3D) -> AABB:
	var result := AABB()
	var first := true
	for x in [bounds.position.x, bounds.end.x]:
		for y in [bounds.position.y, bounds.end.y]:
			for z in [bounds.position.z, bounds.end.z]:
				var point := transform * Vector3(x, y, z)
				if first:
					result = AABB(point, Vector3.ZERO)
					first = false
				else:
					result = result.expand(point)
	return result
