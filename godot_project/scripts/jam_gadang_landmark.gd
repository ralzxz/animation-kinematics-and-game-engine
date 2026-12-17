@tool
extends Node3D
## Module 4 (Lab 3.2) -- Bring-your-own heritage landmark from Module 3
## (Jam Gadang low-poly model + converted 1024x1024 PNG texture atlas),
## placed at the origin as the centerpiece of the spline tour, with a
## runtime [B] toggle to compare against the starter TempleBlockout.

@export var model_mesh: Mesh = preload("res://assets/jam-gadang.obj")
@export var texture_image: Texture2D = preload("res://assets/jam-gadang-tex.png")
@export var model_scale: float = 4.0
@export var temple_blockout_path: NodePath = ^"../TempleBlockout"
@export var camera_path_node: NodePath = ^"../CameraPath"
@export var show_jam_gadang: bool = true

var _tower_mesh: MeshInstance3D
var _plaza_mesh: MeshInstance3D
var _label: Label3D


func _ready() -> void:
	_build_plaza()
	_build_tour_markers()
	_build_jam_gadang()
	_build_label()
	_sync_visibility()

	if not Engine.is_editor_hint():
		print("[JamGadang] Landmark ready at origin (scale=%.1fx, texture=jam-gadang-tex.png) | press [B] to toggle vs TempleBlockout" % model_scale)


func _build_plaza() -> void:
	_plaza_mesh = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 10.5
	disc.bottom_radius = 10.5
	disc.height = 0.04
	disc.radial_segments = 48
	_plaza_mesh.mesh = disc
	_plaza_mesh.position = Vector3(0.0, -0.02, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.25, 0.23)
	mat.roughness = 0.95
	_plaza_mesh.material_override = mat
	add_child(_plaza_mesh)


func _build_tour_markers() -> void:
	var cam_path := get_node_or_null(camera_path_node) as Path3D
	if cam_path == null or cam_path.curve == null or cam_path.curve.get_point_count() < 2:
		return
	var marker_mat := StandardMaterial3D.new()
	marker_mat.albedo_color = Color(0.83, 0.68, 0.30)
	marker_mat.roughness = 0.7
	var n_pts := cam_path.curve.get_point_count()
	for i in range(0, n_pts, 2):
		var p := cam_path.curve.get_point_position(i)
		var dot := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.14
		cyl.bottom_radius = 0.16
		cyl.height = 0.02
		dot.mesh = cyl
		dot.position = Vector3(p.x, 0.01, p.z)
		dot.material_override = marker_mat
		add_child(dot)


func _build_jam_gadang() -> void:
	_tower_mesh = MeshInstance3D.new()
	_tower_mesh.mesh = model_mesh
	_tower_mesh.scale = Vector3.ONE * model_scale
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture_image
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.roughness = 0.85
	_tower_mesh.material_override = mat
	add_child(_tower_mesh)


func _build_label() -> void:
	_label = Label3D.new()
	_label.position = Vector3(0.0, 7.1, 0.0)
	_label.font_size = 42
	_label.pixel_size = 0.006
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.outline_size = 6
	add_child(_label)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
		show_jam_gadang = not show_jam_gadang
		_sync_visibility()
		print("[Landmark Toggle] Active building: %s" % ("Jam Gadang (Module 3)" if show_jam_gadang else "TempleBlockout (Starter)"))


func _sync_visibility() -> void:
	if _tower_mesh != null:
		_tower_mesh.visible = show_jam_gadang
	var temple := get_node_or_null(temple_blockout_path) as Node3D
	if temple != null:
		temple.visible = not show_jam_gadang
	if _label != null:
		if show_jam_gadang:
			_label.text = "Jam Gadang (Modul 3)\n[B] Switch to TempleBlockout"
			_label.position = Vector3(0.0, 7.1, 0.0)
		else:
			_label.text = "TempleBlockout (Starter)\n[B] Switch to Jam Gadang"
			_label.position = Vector3(0.0, 6.4, 0.0)
