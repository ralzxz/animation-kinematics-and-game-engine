@tool
extends Node3D
## Module 4 -- Euler (gimbal lock) vs Quaternion (slerp) side by side.
## (@tool: the cubes are drawn in the editor too, standing still there.)
## Mirrors code/Module4/quaternion.py's gimbal_lock_demo(): two cubes driven
## by Euler angles with yaw pinned at 90 deg fight each other for the same
## visual rotation (only pitch - roll is observable), while a third cube
## driven by slerp between two quaternions rotates smoothly with no lock.

var _euler_cube: MeshInstance3D
var _quat_cube: MeshInstance3D
var _euler_label: Label3D
var _quat_label: Label3D
var _t := 0.0


func _ready() -> void:
	_euler_cube = _make_cube(Vector3(-1.25, 1.5, 0), Color(0.9, 0.3, 0.2))
	# Match quaternion.py (Rz * Ry * Rx) so middle axis is Y (yaw), not Godot's default YXZ.
	_euler_cube.rotation_order = EULER_ORDER_ZYX
	_quat_cube = _make_cube(Vector3(1.25, 1.5, 0), Color(0.2, 0.7, 0.9))

	_euler_label = _make_label(Vector3(-1.25, 2.65, 0), "Euler ZYX (yaw=90 LOCKED)\npitch - roll = 10 deg")
	_quat_label = _make_label(Vector3(1.25, 2.65, 0), "Quaternion slerp\nsmooth 0 -> 120 deg")

	if not Engine.is_editor_hint():
		_print_gimbal_lock_verification()


func _make_cube(pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = BoxMesh.new()
	mesh_instance.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh_instance.material_override = mat
	add_child(mesh_instance)
	return mesh_instance


func _make_label(pos: Vector3, initial_text: String) -> Label3D:
	var label := Label3D.new()
	label.position = pos
	label.text = initial_text
	label.font_size = 38
	label.pixel_size = 0.0052
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 6
	add_child(label)
	return label


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return  # show the cubes in the editor, but only spin them while playing
	_t += delta

	# Euler cube: yaw pinned at 90 deg (the lock condition); pitch and roll
	# both swing but only their difference shows up on screen.
	var pitch := 20.0 * sin(_t)
	var roll := 20.0 * sin(_t) - 10.0  # pitch - roll = 10 deg, constant -> locked
	_euler_cube.rotation = Vector3(deg_to_rad(pitch), deg_to_rad(90.0), deg_to_rad(roll))
	if _euler_label != null:
		_euler_label.text = "Euler ZYX (yaw=90 LOCKED)\npitch=%.1f roll=%.1f (diff=10.0)" % [pitch, roll]

	# Quaternion cube: smooth slerp between two independent orientations,
	# never loses a degree of freedom.
	var q0 := Quaternion(Vector3.UP, deg_to_rad(0.0))
	var q1 := Quaternion(Vector3(1, 1, 0).normalized(), deg_to_rad(120.0))
	var s := (sin(_t) + 1.0) * 0.5
	var q_curr := q0.slerp(q1, s)
	_quat_cube.basis = Basis(q_curr)
	if _quat_label != null:
		_quat_label.text = "Quaternion slerp (s=%.2f)\nangle=%.1f deg (smooth)" % [s, rad_to_deg(q_curr.get_angle())]


func _print_gimbal_lock_verification() -> void:
	var b1 := Basis.from_euler(Vector3(deg_to_rad(20.0), deg_to_rad(90.0), deg_to_rad(10.0)), EULER_ORDER_ZYX)
	var b2 := Basis.from_euler(Vector3(deg_to_rad(15.0), deg_to_rad(90.0), deg_to_rad(5.0)), EULER_ORDER_ZYX)
	var b3 := Basis.from_euler(Vector3(deg_to_rad(10.0), deg_to_rad(90.0), deg_to_rad(0.0)), EULER_ORDER_ZYX)
	var d12 := _max_basis_diff(b1, b2)
	var d13 := _max_basis_diff(b1, b3)
	var q0 := Quaternion(Vector3.UP, 0.0)
	var q1 := Quaternion(Vector3(1, 1, 0).normalized(), deg_to_rad(120.0))
	var q_mid := q0.slerp(q1, 0.5)
	var quat_diff := _max_basis_diff(Basis(q0), Basis(q_mid))
	print("[GimbalLock ZYX] max|B(20,90,10)-B(15,90,5)|=%s, max|B(20,90,10)-B(10,90,0)|=%s (locked ~0)" % [str(d12), str(d13)])
	print("[Quaternion Slerp] max|B(s=0)-B(s=0.5)|=%.4f (smoothly changes orientation, angle=%.2f deg)" % [quat_diff, rad_to_deg(q_mid.get_angle())])


func _max_basis_diff(a: Basis, b: Basis) -> float:
	var m := 0.0
	for i in range(3):
		for j in range(3):
			m = max(m, abs(a[i][j] - b[i][j]))
	return m
