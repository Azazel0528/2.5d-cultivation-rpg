extends Node3D

const PROJECTILE_SPEED: float = 5.0
const AOE_EXPAND_SPEED: float = 4.0
const AOE_MAX_RADIUS: float = 5.0
const BEAM_WIDTH: float = 0.15
const HIT_DISTANCE: float = 1.5
const CAMERA_OFFSET: Vector3 = Vector3(0, 8, 10)

const ELEMENT_NAMES: Array[String] = ["火", "水", "土", "风", "雷"]
const EFFECT_NAMES: Array[String] = ["标准", "强化", "扩散"]
const FORM_NAMES: Array[String] = ["弹道", "范围", "光束"]

const ELEMENT_COLORS: Array[Color] = [
	Color(1, 0.3, 0.1),
	Color(0.15, 0.4, 0.95),
	Color(0.5, 0.35, 0.15),
	Color(0.7, 0.85, 0.95),
	Color(0.95, 0.85, 0.1)
]

var combo_tried: Array = []
var spell_count: int = 0
var active_fx: Array[Node3D] = []
var active_projectile: MeshInstance3D = null
var active_aoe_ring: MeshInstance3D = null
var projectile_target: Vector3 = Vector3.ZERO
var aoe_origin: Vector3 = Vector3.ZERO

@onready var element_select: OptionButton = $CanvasLayer/SpellPanel/ElementSelect
@onready var effect_select: OptionButton = $CanvasLayer/SpellPanel/EffectSelect
@onready var form_select: OptionButton = $CanvasLayer/SpellPanel/FormSelect
@onready var combo_label: Label = $CanvasLayer/SpellPanel/ComboLabel
@onready var last_spell_label: Label = $CanvasLayer/SpellPanel/LastSpellLabel
@onready var result_label: Label = $CanvasLayer/SpellPanel/ResultLabel
@onready var fx_container: Node3D = $SpellFXContainer
@onready var enemy_container: Node3D = $EnemyContainer
@onready var player_marker: MeshInstance3D = $PlayerMarker
@onready var ground: MeshInstance3D = $Ground
@onready var camera_3d: Camera3D = $Camera3D

func _ready() -> void:
	_setup_materials()
	_init_camera()
	$CanvasLayer/SpellPanel/FireButton.pressed.connect(_on_fire_pressed)
	$CanvasLayer/SpellPanel/ResetButton.pressed.connect(_on_reset_pressed)

func _setup_materials() -> void:
	var player_mat: StandardMaterial3D = StandardMaterial3D.new()
	player_mat.albedo_color = Color(0.2, 0.45, 0.95)
	player_mat.metallic = 0.0
	player_mat.roughness = 0.8
	player_marker.material_override = player_mat

	var enemy_mat: StandardMaterial3D = StandardMaterial3D.new()
	enemy_mat.albedo_color = Color(0.95, 0.25, 0.2)
	enemy_mat.metallic = 0.0
	enemy_mat.roughness = 0.8
	for child in enemy_container.get_children():
		if child is MeshInstance3D:
			child.material_override = enemy_mat.duplicate()

	var ground_mat: StandardMaterial3D = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.35, 0.35, 0.38)
	ground_mat.metallic = 0.0
	ground_mat.roughness = 1.0
	ground.material_override = ground_mat

func _init_camera() -> void:
	_update_camera_position()

func _update_camera_position() -> void:
	var player_pos: Vector3 = player_marker.global_position
	camera_3d.global_position = player_pos + CAMERA_OFFSET
	camera_3d.look_at(player_pos, Vector3.UP)

func _on_fire_pressed() -> void:
	var elem_idx: int = element_select.selected
	var eff_idx: int = effect_select.selected
	var form_idx: int = form_select.selected

	var combo_key: String = "%d-%d-%d" % [elem_idx, eff_idx, form_idx]
	if combo_key not in combo_tried:
		combo_tried.append(combo_key)
	spell_count += 1

	var combo_name: String = "%s·%s·%s" % [
		ELEMENT_NAMES[elem_idx],
		EFFECT_NAMES[eff_idx],
		FORM_NAMES[form_idx]
	]
	last_spell_label.text = "上一法术：" + combo_name
	combo_label.text = "已尝试：%d 种组合 | 发射：%d 次" % [combo_tried.size(), spell_count]

	clear_active_fx()
	match form_idx:
		0:
			_spawn_projectile(elem_idx, eff_idx)
		1:
			_spawn_aoe(elem_idx, eff_idx)
		2:
			_spawn_beam(elem_idx, eff_idx)

func _spawn_projectile(elem_idx: int, eff_idx: int) -> void:
	var sphere: MeshInstance3D = MeshInstance3D.new()
	var sphere_mesh: SphereMesh = SphereMesh.new()
	sphere_mesh.material = _make_element_material(elem_idx, eff_idx, true)
	sphere.mesh = sphere_mesh

	var base_size: float = 0.35
	match eff_idx:
		0:
			sphere.scale = Vector3(base_size, base_size, base_size)
		1:
			sphere.scale = Vector3(base_size * 1.8, base_size * 1.8, base_size * 1.8)
		2:
			sphere.scale = Vector3(base_size * 0.5, base_size * 0.5, base_size * 0.5)

	var player_pos: Vector3 = player_marker.global_position
	sphere.global_position = player_pos + Vector3(0, 1.0, 0)

	var center_target: Vector3 = _get_enemy_center()
	projectile_target = center_target + Vector3(0, 1.0, 0)

	fx_container.add_child(sphere)
	active_projectile = sphere

	active_fx.append(sphere)

	if eff_idx == 2:
		_spawn_spread_projectiles(elem_idx, sphere.global_position, center_target)

func _spawn_spread_projectiles(elem_idx: int, origin: Vector3, target_center: Vector3) -> void:
	var offsets: Array[Vector3] = [
		Vector3(0, 0, 1.5),
		Vector3(0, 0, -1.5),
		Vector3(1.5, 0, 0),
		Vector3(-1.5, 0, 0)
	]
	for off in offsets:
		var sphere: MeshInstance3D = MeshInstance3D.new()
		var sphere_mesh: SphereMesh = SphereMesh.new()
		sphere_mesh.material = _make_element_material(elem_idx, 0, false)
		sphere.mesh = sphere_mesh
		sphere.scale = Vector3(0.25, 0.25, 0.25)
		sphere.global_position = origin
		fx_container.add_child(sphere)
		active_fx.append(sphere)

func _spawn_aoe(elem_idx: int, eff_idx: int) -> void:
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	var inner_radius: float = 0.05
	var outer_radius: float = 0.1
	match eff_idx:
		0:
			outer_radius = 0.12
		1:
			outer_radius = 0.2
		2:
			inner_radius = 0.02
			outer_radius = 0.06

	torus.inner_radius = inner_radius
	torus.outer_radius = outer_radius
	torus.material = _make_element_material(elem_idx, eff_idx, true)

	ring.mesh = torus

	var center_target: Vector3 = _get_enemy_center()
	aoe_origin = center_target + Vector3(0, 0.5, 0)
	ring.global_position = aoe_origin
	ring.scale = Vector3(0.3, 0.3, 0.3)
	ring.rotation_degrees = Vector3(90, 0, 0)

	fx_container.add_child(ring)
	active_aoe_ring = ring
	active_fx.append(ring)

func _spawn_beam(elem_idx: int, eff_idx: int) -> void:
	var player_pos: Vector3 = player_marker.global_position
	var target_pos: Vector3 = _get_enemy_center()
	var mid: Vector3 = (player_pos + target_pos) * 0.5 + Vector3(0, 1.0, 0)
	var direction: Vector3 = (target_pos - player_pos).normalized()
	var length: float = player_pos.distance_to(target_pos)

	var beam_count: int = 1
	var offsets: Array[float] = [0.0]
	match eff_idx:
		1:
			length *= 1.4
		2:
			beam_count = 3
			offsets = [0.0, 0.4, -0.4]

	for offset_z in offsets:
		var box: MeshInstance3D = MeshInstance3D.new()
		var box_mesh: BoxMesh = BoxMesh.new()
		var width: float = BEAM_WIDTH
		match eff_idx:
			1:
				width = BEAM_WIDTH * 2.0
			2:
				width = BEAM_WIDTH * 0.6

		box_mesh.size = Vector3(width, width, length)
		box_mesh.material = _make_element_material(elem_idx, eff_idx, true)
		box.mesh = box_mesh

		var beam_pos: Vector3 = mid + Vector3(0, 0, offset_z)
		box.global_position = beam_pos

		var look_target: Vector3 = target_pos + Vector3(0, 1.0, offset_z)
		box.look_at(look_target, Vector3.UP)

		fx_container.add_child(box)
		active_fx.append(box)

	_check_hits(_get_enemy_center(), eff_idx)

func _make_element_material(elem_idx: int, eff_idx: int, emissive: bool) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = ELEMENT_COLORS[elem_idx]
	if eff_idx == 1:
		mat.albedo_color = mat.albedo_color.lightened(0.2)
	if emissive:
		mat.emission_enabled = true
		mat.emission = mat.albedo_color * 0.4
	mat.metallic = 0.0
	mat.roughness = 0.3
	return mat

func _get_enemy_center() -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	var count: int = 0
	for child in enemy_container.get_children():
		if child is MeshInstance3D:
			sum += child.global_position
			count += 1
	if count == 0:
		return Vector3(2, 0.5, 0)
	return sum / count

func _check_hits(hit_origin: Vector3, eff_idx: int) -> void:
	var hit_radius: float = HIT_DISTANCE
	match eff_idx:
		0:
			hit_radius = 1.5
		1:
			hit_radius = 3.0
		2:
			hit_radius = 1.0

	var hit_count: int = 0
	for child in enemy_container.get_children():
		if child is MeshInstance3D:
			var dist: float = child.global_position.distance_to(hit_origin)
			if dist <= hit_radius:
				hit_count += 1
				_flash_hit(child)

	result_label.text = "命中：%d 个敌人（范围 %.1f）" % [hit_count, hit_radius]

func _check_projectile_hit(proj_pos: Vector3, eff_idx: int) -> void:
	var hit_radius: float = HIT_DISTANCE
	match eff_idx:
		0:
			hit_radius = 1.5
		1:
			hit_radius = 2.5
		2:
			hit_radius = 0.8

	var hit_count: int = 0
	for child in enemy_container.get_children():
		if child is MeshInstance3D:
			var dist: float = child.global_position.distance_to(proj_pos)
			if dist <= hit_radius:
				hit_count += 1
				_flash_hit(child)

	if hit_count > 0:
		result_label.text = "命中：%d 个敌人" % hit_count

func _flash_hit(target: MeshInstance3D) -> void:
	var tween: Tween = create_tween()
	var mat: StandardMaterial3D = target.material_override as StandardMaterial3D
	if mat:
		var orig_color: Color = mat.albedo_color
		mat.emission_enabled = true
		mat.emission = Color(1, 1, 1) * 1.5
		tween.tween_callback(func():
			if is_instance_valid(mat):
				mat.emission_enabled = false
				mat.albedo_color = orig_color
		).set_delay(0.3)

func clear_active_fx() -> void:
	for fx in active_fx:
		if is_instance_valid(fx):
			fx.queue_free()
	active_fx.clear()
	active_projectile = null
	active_aoe_ring = null

func _on_reset_pressed() -> void:
	clear_active_fx()
	combo_tried.clear()
	spell_count = 0
	combo_label.text = "已尝试：0 种组合"
	last_spell_label.text = "上一法术：-"
	result_label.text = "命中：-"
	for child in enemy_container.get_children():
		if child is MeshInstance3D:
			var mat: StandardMaterial3D = child.material_override as StandardMaterial3D
			if mat:
				mat.emission_enabled = false
				mat.albedo_color = Color(0.95, 0.25, 0.2)

func _process(delta: float) -> void:
	_update_camera_position()
	
	if is_instance_valid(active_projectile):
		var dir: Vector3 = (projectile_target - active_projectile.global_position).normalized()
		active_projectile.global_position += dir * PROJECTILE_SPEED * delta
		if active_projectile.global_position.distance_to(projectile_target) < 0.5:
			var elem_idx: int = element_select.selected
			var eff_idx: int = effect_select.selected
			_check_projectile_hit(active_projectile.global_position, eff_idx)
			active_projectile.queue_free()
			active_projectile = null

	if is_instance_valid(active_aoe_ring):
		var current_scale: float = active_aoe_ring.scale.x
		var new_scale: float = current_scale + AOE_EXPAND_SPEED * delta
		active_aoe_ring.scale = Vector3(new_scale, new_scale, new_scale)
		active_aoe_ring.global_position = aoe_origin

		var eff_idx: int = effect_select.selected
		var hit_radius: float = new_scale * 2.0
		match eff_idx:
			0:
				hit_radius *= 1.0
			1:
				hit_radius *= 1.8
			2:
				hit_radius *= 0.6

		var hit_count: int = 0
		for child in enemy_container.get_children():
			if child is MeshInstance3D:
				var dist: float = child.global_position.distance_to(aoe_origin)
				if dist <= hit_radius:
					hit_count += 1
		result_label.text = "AoE 范围：%.1f | 覆盖：%d 个敌人" % [hit_radius, hit_count]

		if new_scale >= AOE_MAX_RADIUS:
			active_aoe_ring.queue_free()
			active_aoe_ring = null
