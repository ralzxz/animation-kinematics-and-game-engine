@tool
extends Node3D
## Module 4 (Lab 3) -- Articulated 3D character asset (Farmer by Quaternius, CC0).
## Plays the imported rig's Idle animation in Lab 3.1; extended in Lab 3.2-3.3
## for tour movement and Euler-vs-Quaternion spine rotation testing.

@export var idle_animation: StringName = &"CharacterArmature|Idle"

var _model: Node3D
var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer
var _label: Label3D


func _ready() -> void:
	_model = get_node_or_null("FarmerModel") as Node3D
	if _model != null:
		_skeleton = _model.find_child("Skeleton3D", true, false) as Skeleton3D
		_anim_player = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer

	_label = Label3D.new()
	_label.position = Vector3(0.0, 2.25, 0.0)
	_label.text = "Farmer Rig (CC0)\nSkeleton3D: 62 bones"
	_label.font_size = 38
	_label.pixel_size = 0.008
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.outline_size = 6
	add_child(_label)

	if Engine.is_editor_hint():
		return

	if _anim_player != null and _anim_player.has_animation(idle_animation):
		var anim := _anim_player.get_animation(idle_animation)
		if anim != null:
			anim.loop_mode = Animation.LOOP_LINEAR
		_anim_player.play(idle_animation)

	if _skeleton != null:
		var torso_idx := _skeleton.find_bone("Torso")
		print("[FarmerRig] Skeleton3D loaded: bones=%d | Torso idx=%d | anim=%s" % [
			_skeleton.get_bone_count(), torso_idx, str(idle_animation)
		])
