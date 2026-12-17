@tool
extends Node3D
## Module 4 (Lab 3) -- Articulated 3D character asset (Farmer by Quaternius, CC0).
## Lab 3.1: Imports the 62-bone Skeleton3D and 24 clips.
## Lab 3.2: Walks along the ground projection of CameraPath's Catmull-Rom
## spline using CharacterArmature|Walk and Quaternion.slerp() orientation,
## with [W] to toggle Walk <-> Idle.
## Lab 3.3: Forced-orientation Euler YXZ (pitch=90 deg gimbal lock) vs
## Quaternion slerp test on the heavy-rotation spine joint ("Torso", idx=4),
## cycled via [T].

enum TorsoTestMode {
	TOUR,
	EULER_LOCKED,
	QUATERNION_SLERP,
}

@export var walk_animation: StringName = &"CharacterArmature|Walk"
@export var idle_animation: StringName = &"CharacterArmature|Idle"
@export var camera_path_node: NodePath = ^"../CameraPath"
@export var walk_speed: float = 1.8
@export var turn_slerp_speed: float = 8.0
@export var is_walking: bool = true

var _model: Node3D
var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer
var _label: Label3D
var _ground_curve: Curve3D
var _path_length: float = 0.0
var _distance: float = 0.0
var _direction: float = 1.0

var _torso_idx: int = -1
var _torso_rest_rot: Quaternion = Quaternion.IDENTITY
var _test_mode: TorsoTestMode = TorsoTestMode.TOUR
var _test_t: float = 0.0


func _ready() -> void:
	_model = get_node_or_null("FarmerModel") as Node3D
	if _model != null:
		_skeleton = _model.find_child("Skeleton3D", true, false) as Skeleton3D
		_anim_player = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer

	_label = Label3D.new()
	_label.position = Vector3(0.0, 2.35, 0.0)
	_label.font_size = 38
	_label.pixel_size = 0.0052
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.outline_size = 6
	add_child(_label)
	_update_label()

	if Engine.is_editor_hint():
		return

	_setup_animation_loop(walk_animation)
	_setup_animation_loop(idle_animation)
	_build_ground_curve()
	_apply_animation()

	if _skeleton != null:
		_torso_idx = _skeleton.find_bone("Torso")
		if _torso_idx >= 0:
			_torso_rest_rot = _skeleton.get_bone_rest(_torso_idx).basis.get_rotation_quaternion()
		print("[FarmerRig] Skeleton3D loaded: bones=%d | Torso idx=%d | tour_len=%.2f m | anim=%s" % [
			_skeleton.get_bone_count(), _torso_idx, _path_length,
			str(walk_animation if is_walking else idle_animation)
		])
		_print_torso_euler_vs_quat_test()


func _setup_animation_loop(anim_name: StringName) -> void:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	var anim := _anim_player.get_animation(anim_name)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR


func _build_ground_curve() -> void:
	var cam_path := get_node_or_null(camera_path_node) as Path3D
	if cam_path == null or cam_path.curve == null or cam_path.curve.get_point_count() < 2:
		return
	_ground_curve = Curve3D.new()
	for i in range(cam_path.curve.get_point_count()):
		var p := cam_path.curve.get_point_position(i)
		_ground_curve.add_point(Vector3(p.x, 0.0, p.z))
	_path_length = _ground_curve.get_baked_length()
	if _path_length > 0.0:
		_distance = 0.0
		_snap_to_curve(0.0, 1.0)


func _snap_to_curve(dist: float, dir_sign: float) -> void:
	if _ground_curve == null or _path_length <= 0.0:
		return
	position = _ground_curve.sample_baked(dist)
	var dir := _sample_tangent(dist, dir_sign)
	if dir.length_squared() > 1e-6:
		# FarmerModel faces +Z in local space; looking_at aligns -Z, so pass -dir.
		transform.basis = Basis.looking_at(-dir, Vector3.UP)


func _sample_tangent(dist: float, dir_sign: float) -> Vector3:
	var eps := 0.25
	var p_ahead := _ground_curve.sample_baked(clampf(dist + dir_sign * eps, 0.0, _path_length))
	var p_behind := _ground_curve.sample_baked(clampf(dist - dir_sign * eps, 0.0, _path_length))
	var dir := p_ahead - p_behind
	dir.y = 0.0
	return dir.normalized() if dir.length_squared() > 1e-6 else Vector3.FORWARD


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if _test_mode != TorsoTestMode.TOUR:
		_process_torso_test(delta)
		return

	if _ground_curve == null:
		_build_ground_curve()
	if not is_walking or _ground_curve == null or _path_length <= 0.0:
		return

	_distance += _direction * walk_speed * delta
	if _distance >= _path_length:
		_distance = _path_length
		_direction = -1.0
	elif _distance <= 0.0:
		_distance = 0.0
		_direction = 1.0

	position = _ground_curve.sample_baked(_distance)
	var dir := _sample_tangent(_distance, _direction)
	if dir.length_squared() > 1e-6:
		var target_quat := Basis.looking_at(-dir, Vector3.UP).get_rotation_quaternion()
		var current_quat := transform.basis.get_rotation_quaternion()
		var alpha := clampf(turn_slerp_speed * delta, 0.0, 1.0)
		transform.basis = Basis(current_quat.slerp(target_quat, alpha))

	_update_label()


func _process_torso_test(delta: float) -> void:
	if _skeleton == null or _torso_idx < 0:
		return
	_test_t += delta
	if _test_mode == TorsoTestMode.EULER_LOCKED:
		var swing := 30.0 * sin(_test_t * 1.6)
		var yaw_deg := 15.0 + swing
		var roll_deg := swing  # yaw - roll = 15.0 deg constant -> gimbal lock
		var b_euler := Basis.from_euler(
			Vector3(deg_to_rad(90.0), deg_to_rad(yaw_deg), deg_to_rad(roll_deg)),
			EULER_ORDER_YXZ
		)
		_skeleton.set_bone_pose_rotation(_torso_idx, _torso_rest_rot * b_euler.get_rotation_quaternion())
		if _label != null:
			_label.text = "Torso Euler YXZ (pitch=90 LOCKED) [T]\nyaw=%.1f roll=%.1f (yaw-roll=15.0, frozen)" % [yaw_deg, roll_deg]
	elif _test_mode == TorsoTestMode.QUATERNION_SLERP:
		var s := (sin(_test_t * 1.6) + 1.0) * 0.5
		var q_bent := Quaternion(Vector3.UP, deg_to_rad(15.0)) * Quaternion(Vector3.RIGHT, deg_to_rad(90.0))
		var q_left := Quaternion(Vector3.BACK, deg_to_rad(-35.0)) * q_bent
		var q_right := Quaternion(Vector3.BACK, deg_to_rad(35.0)) * q_bent
		var q_curr := q_left.slerp(q_right, s)
		_skeleton.set_bone_pose_rotation(_torso_idx, _torso_rest_rot * q_curr)
		if _label != null:
			_label.text = "Torso Quaternion Slerp (pitch=90) [T]\ns=%.2f | lateral tilt=%.1f deg (smooth)" % [s, lerpf(-35.0, 35.0, s)]


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	if event.keycode == KEY_W:
		if _test_mode != TorsoTestMode.TOUR:
			_set_test_mode(TorsoTestMode.TOUR)
		else:
			is_walking = not is_walking
			_apply_animation()
			_update_label()
			print("[FarmerRig] Tour state: %s at s=%.2f/%.2f m" % [
				"Walk" if is_walking else "Idle", _distance, _path_length
			])
	elif event.keycode == KEY_T:
		var next_mode := ((_test_mode + 1) % 3) as TorsoTestMode
		_set_test_mode(next_mode)


func _set_test_mode(mode: TorsoTestMode) -> void:
	_test_mode = mode
	_test_t = 0.0
	if _test_mode == TorsoTestMode.TOUR:
		if _skeleton != null:
			_skeleton.reset_bone_poses()
		_apply_animation()
		_update_label()
		print("[FarmerRig] Mode: TOUR (normal spline walk/idle)")
	else:
		if _anim_player != null:
			_anim_player.stop()
		if _skeleton != null:
			_skeleton.reset_bone_poses()
		_process_torso_test(0.0)
		if _test_mode == TorsoTestMode.EULER_LOCKED:
			print("[FarmerRig] Mode: TORSO EULER YXZ TEST (pitch=90 deg, yaw-roll=15 deg -> LOCKED)")
			_print_torso_euler_vs_quat_test()
		else:
			print("[FarmerRig] Mode: TORSO QUATERNION SLERP TEST (pitch=90 deg, lateral roll -35..+35 deg -> FREE)")
			_print_torso_euler_vs_quat_test()


func _apply_animation() -> void:
	if _anim_player == null:
		return
	var target_anim := walk_animation if is_walking else idle_animation
	if _anim_player.has_animation(target_anim):
		_anim_player.play(target_anim)


func _update_label() -> void:
	if _label == null or _test_mode != TorsoTestMode.TOUR:
		return
	var state := "Walk" if is_walking else "Idle"
	var ratio := (_distance / _path_length) if _path_length > 0.0 else 0.0
	_label.text = "Farmer Tour (%s, CC0) [W]/[T]\ns=%.2f | pos=(%.1f, %.1f)" % [
		state, ratio, position.x, position.z
	]


func _print_torso_euler_vs_quat_test() -> void:
	var b1 := Basis.from_euler(Vector3(deg_to_rad(90.0), deg_to_rad(30.0), deg_to_rad(15.0)), EULER_ORDER_YXZ)
	var b2 := Basis.from_euler(Vector3(deg_to_rad(90.0), deg_to_rad(15.0), deg_to_rad(0.0)), EULER_ORDER_YXZ)
	var b3 := Basis.from_euler(Vector3(deg_to_rad(90.0), deg_to_rad(0.0), deg_to_rad(-15.0)), EULER_ORDER_YXZ)
	var d12 := _max_basis_diff(b1, b2)
	var d13 := _max_basis_diff(b1, b3)

	var q_bent := Quaternion(Vector3.UP, deg_to_rad(15.0)) * Quaternion(Vector3.RIGHT, deg_to_rad(90.0))
	var q_left := Quaternion(Vector3.BACK, deg_to_rad(-35.0)) * q_bent
	var q_right := Quaternion(Vector3.BACK, deg_to_rad(35.0)) * q_bent
	var q_mid := q_left.slerp(q_right, 0.5)
	var q_diff_mid := _max_basis_diff(Basis(q_left), Basis(q_mid))
	var q_diff_full := _max_basis_diff(Basis(q_left), Basis(q_right))

	print("[Torso Lab3.3 Euler YXZ @ pitch=90] max|B(90,30,15)-B(90,15,0)|=%s, max|B(90,30,15)-B(90,0,-15)|=%s (LOCKED ~0)" % [
		str(d12), str(d13)
	])
	print("[Torso Lab3.3 Quaternion Slerp @ pitch=90] max|B(left)-B(mid)|=%.4f, max|B(left)-B(right)|=%.4f (smooth, 0 lock)" % [
		q_diff_mid, q_diff_full
	])


func _max_basis_diff(a: Basis, b: Basis) -> float:
	var m := 0.0
	for i in range(3):
		for j in range(3):
			m = max(m, abs(a[i][j] - b[i][j]))
	return m
