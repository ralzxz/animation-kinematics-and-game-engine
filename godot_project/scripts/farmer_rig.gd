@tool
extends Node3D
## Module 4 (Lab 3) -- Articulated 3D character asset (Farmer by Quaternius, CC0).
## Lab 3.1: Imports the 62-bone Skeleton3D and 24 clips.
## Lab 3.2: Walks along the ground projection of CameraPath's Catmull-Rom
## spline using CharacterArmature|Walk and Quaternion.slerp() orientation,
## with [W] to toggle Walk <-> Idle.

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
		var torso_idx := _skeleton.find_bone("Torso")
		print("[FarmerRig] Skeleton3D loaded: bones=%d | Torso idx=%d | tour_len=%.2f m | anim=%s" % [
			_skeleton.get_bone_count(), torso_idx, _path_length,
			str(walk_animation if is_walking else idle_animation)
		])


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


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_W:
		is_walking = not is_walking
		_apply_animation()
		_update_label()
		print("[FarmerRig] Tour state: %s at s=%.2f/%.2f m" % [
			"Walk" if is_walking else "Idle", _distance, _path_length
		])


func _apply_animation() -> void:
	if _anim_player == null:
		return
	var target_anim := walk_animation if is_walking else idle_animation
	if _anim_player.has_animation(target_anim):
		_anim_player.play(target_anim)


func _update_label() -> void:
	if _label == null:
		return
	var state := "Walk" if is_walking else "Idle"
	var ratio := (_distance / _path_length) if _path_length > 0.0 else 0.0
	_label.text = "Farmer Tour (%s, CC0) [W]\ns=%.2f | pos=(%.1f, %.1f)" % [
		state, ratio, position.x, position.z
	]
