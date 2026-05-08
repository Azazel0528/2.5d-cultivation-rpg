extends Node3D

const PROJECTILE_SPEED: float = 5.0
const AOE_EXPAND_SPEED: float = 4.0
const AOE_MAX_RADIUS: float = 5.0
const BEAM_LENGTH: float = 12.0
const HIT_DISTANCE: float = 1.5
const CAMERA_OFFSET: Vector3 = Vector3(0, 8, 10)

const CARRIER_MAX_CHARGES: Dictionary = {
	0: 3,
	1: 5,
	2: 2
}

const ELEMENT_NAMES: Array[String] = ["金", "木", "水", "火", "土"]
const EFFECT_NAMES: Array[String] = ["强力", "节能", "广泛", "三重", "双重"]
const FORM_NAMES: Array[String] = ["长条", "散发", "聚焦", "弹道", "广域扩散"]
const CARRIER_NAMES: Array[String] = ["符箓", "法杖", "飞剑"]

const ELEMENT_COLORS: Array[Color] = [
	Color(0.95, 0.8, 0.1),
	Color(0.2, 0.7, 0.25),
	Color(0.15, 0.4, 0.95),
	Color(0.95, 0.25, 0.15),
	Color(0.55, 0.35, 0.15)
]

var combo_tried: Array = []
var spell_count: int = 0
var charges: int = 0
var active_fx: Array[Node3D] = []
var active_projectile: MeshInstance3D = null
var active_aoe_ring: MeshInstance3D = null
var projectile_targets: Array[Vector3] = []
var aoe_origin: Vector3 = Vector3.ZERO

@onready var element_select: OptionButton = $CanvasLayer/SpellPanel/ElementSelect
@onready var effect_select: OptionButton = $CanvasLayer/SpellPanel/EffectSelect
@onready var form_select: OptionButton = $CanvasLayer/SpellPanel/FormSelect
@onready var carrier_select: OptionButton = $CanvasLayer/SpellPanel/CarrierSelect
@onready var charge_bar_fill: ColorRect = $CanvasLayer/SpellPanel/ChargeBarFill
@onready var charge_bar_bg: ColorRect = $CanvasLayer/SpellPanel/ChargeBarBg
@onready var charge_label: Label = $CanvasLayer/SpellPanel/ChargeLabel
@onready var combo_label: Label = $CanvasLayer/SpellPanel/ComboLabel
@onready var last_spell_label: Label = $CanvasLayer/SpellPanel/LastSpellLabel
@onready var result_label: Label = $CanvasLayer/SpellPanel/ResultLabel
@onready var fire_button: Button = $CanvasLayer/SpellPanel/FireButton
@onready var fx_container: Node3D = $SpellFXContainer
@onready var enemy_container: Node3D = $EnemyContainer
@onready var player_marker: MeshInstance3D = $PlayerMarker
@onready var ground: MeshInstance3D = $Ground
@onready var camera_3d: Camera3D = $Camera3D

func _ready() -> void:
	_setup_materials()
	_init_camera()
	_init_carrier()
	fire_button.pressed.connect(_on_fire_pressed)
	$CanvasLayer/SpellPanel/ResetButton.pressed.connect(_on_reset_pressed)
	carrier_select.item_selected.connect(_on_carrier_changed)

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

func _init_carrier() -> void:
	var idx: int = carrier_select.selected
	charges = CARRIER_MAX_CHARGES[idx]
	_update_charge_display()

func _on_carrier_changed(idx: int) -> void:
	charges = CARRIER_MAX_CHARGES[idx]
	_update_charge_display()

func _update_charge_display() -> void:
	var max_c: int = CARRIER_MAX_CHARGES[carrier_select.selected]
	charge_label.text = "剩余：%d / %d 次" % [charges, max_c]
	if charge_bar_bg:
		var max_width: float = charge_bar_bg.offset_right - charge_bar_bg.offset_left
		var fill_width: float = max_width * (float(charges) / float(max_c))
		charge_bar_fill.offset_right = charge_bar_fill.offset_left + fill_width

func _on_fire_pressed() -> void:
	if charges <= 0:
		result_label.text = "载体已耗尽！重置获取新载体"
		return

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

	charges -= 1
	_update_charge_display()

	clear_active_fx()
	match form_idx:
		0:
			_spawn_beam(elem_idx, eff_idx)
		1:
			_spawn_scatter(elem_idx, eff_idx)
		2:
			_spawn_focused(elem_idx, eff_idx)
		3:
			_spawn_projectile(elem_idx, eff_idx)
		4:
			_spawn_aoe(elem_idx, eff_idx)

func _spawn_projectile(elem_idx: int, eff_idx: int) -> void:
	var instances: int = _get_effect_instance_count(eff_idx)
	var spread_angle: float = 0.15
	if instances > 1:
		spread_angle = 0.25 / (instances - 1)

	for inst in range(instances):
		var sphere: MeshInstance3D = MeshInstance3D.new()
		var sphere_mesh: SphereMesh = SphereMesh.new()
		sphere_mesh.material = _make_element_material(elem_idx, eff_idx, true)
		sphere.mesh = sphere_mesh

		var size_mult: float = _get_effect_size(eff_idx)
		sphere.scale = Vector3(size_mult * 0.35, size_mult * 0.35, size_mult * 0.35)

		var player_pos: Vector3 = player_marker.global_position
		var center_target: Vector3 = _get_enemy_center()

		fx_container.add_child(sphere)

		var offset_z: float = (inst - (instances - 1) * 0.5) * spread_angle
		var spawn_pos: Vector3 = player_pos + Vector3(0, 1.0, offset_z * 2.0)
		sphere.global_position = spawn_pos

		var target_pos: Vector3 = center_target + Vector3(0, 1.0, offset_z)
		projectile_targets.append(target_pos)

		active_fx.append(sphere)

	active_projectile = active_fx.back() if instances == 1 else null

func _get_effect_instance_count(eff_idx: int) -> int:
	match eff_idx:
		3:
			return 3
		4:
			return 2
		_:
			return 1

func _get_effect_size(eff_idx: int) -> float:
	match eff_idx:
		0:
			return 1.8
		1:
			return 0.7
		2:
			return 1.5
		3:
			return 0.6
		4:
			return 1.3
		_:
			return 1.0

func _spawn_scatter(elem_idx: int, eff_idx: int) -> void:
	var instances: int = _get_effect_instance_count(eff_idx) * 3
	var fan_angle: float = 0.8

	for inst in range(instances):
		var sphere: MeshInstance3D = MeshInstance3D.new()
		var sphere_mesh: SphereMesh = SphereMesh.new()
		sphere_mesh.material = _make_element_material(elem_idx, eff_idx, true)
		sphere.mesh = sphere_mesh

		var size_mult: float = _get_effect_size(eff_idx) * 0.5
		sphere.scale = Vector3(size_mult * 0.25, size_mult * 0.25, size_mult * 0.25)

		var player_pos: Vector3 = player_marker.global_position

		fx_container.add_child(sphere)
		sphere.global_position = player_pos + Vector3(0, 1.0, 0)

		var angle_t: float = (inst / float(instances - 1)) - 0.5 if instances > 1 else 0.0
		var target_offset: Vector3 = Vector3(8.0, 0, angle_t * fan_angle * 8.0)
		var target_pos: Vector3 = _get_enemy_center() + Vector3(0, 1.0, 0) + target_offset
		projectile_targets.append(target_pos)

		active_fx.append(sphere)

	active_projectile = null

func _spawn_focused(elem_idx: int, eff_idx: int) -> void:
	var center_target: Vector3 = _get_enemy_center() + Vector3(0, 0.5, 0)

	var instances: int = _get_effect_instance_count(eff_idx)
	for inst in range(instances):
		var sphere: MeshInstance3D = MeshInstance3D.new()
		var sphere_mesh: SphereMesh = SphereMesh.new()
		sphere_mesh.material = _make_element_material(elem_idx, eff_idx, true)
		sphere.mesh = sphere_mesh

		var size_mult: float = _get_effect_size(eff_idx) * 0.5
		sphere.scale = Vector3(size_mult * 0.8, size_mult * 0.8, size_mult * 0.8)

		fx_container.add_child(sphere)

		var offset: Vector3 = Vector3(
			(inst - (instances - 1) * 0.5) * 0.5,
			0,
			(inst - (instances - 1) * 0.5) * 0.5
		)
		sphere.global_position = center_target + offset

		active_fx.append(sphere)

	var hit_radius: float = _get_effect_hit_radius(eff_idx)
	var hit_count: int = 0
	for child in enemy_container.get_children():
		if child is MeshInstance3D:
			var dist: float = child.global_position.distance_to(center_target)
			if dist <= hit_radius:
				hit_count += 1
				_flash_hit(child)

	result_label.text = "聚焦命中：%d 个敌人（范围 %.1f）" % [hit_count, hit_radius]

func _spawn_aoe(elem_idx: int, eff_idx: int) -> void:
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.05
	var outer_r: float = _get_effect_size(eff_idx) * 0.1
	torus.outer_radius = outer_r
	torus.material = _make_element_material(elem_idx, eff_idx, true)
	ring.mesh = torus

	var center_target: Vector3 = _get_enemy_center()
	aoe_origin = center_target + Vector3(0, 0.5, 0)

	fx_container.add_child(ring)
	ring.global_position = aoe_origin
	ring.scale = Vector3(0.3, 0.3, 0.3)
	ring.rotation_degrees = Vector3(90, 0, 0)

	active_aoe_ring = ring
	active_fx.append(ring)

func _spawn_beam(elem_idx: int, eff_idx: int) -> void:
	var player_pos: Vector3 = player_marker.global_position
	var target_pos: Vector3 = _get_enemy_center()
	var length: float = player_pos.distance_to(target_pos) + 2.0

	var instances: int = _get_effect_instance_count(eff_idx)
	var spread: float = 0.3

	for inst in range(instances):
		var box: MeshInstance3D = MeshInstance3D.new()
		var box_mesh: BoxMesh = BoxMesh.new()
		var width: float = _get_effect_size(eff_idx) * 0.15

		box_mesh.size = Vector3(width, width, length)
		box_mesh.material = _make_element_material(elem_idx, eff_idx, true)
		box.mesh = box_mesh

		var offset_z: float = (inst - (instances - 1) * 0.5) * spread
		var mid: Vector3 = (player_pos + target_pos) * 0.5 + Vector3(0, 1.0, offset_z)

		fx_container.add_child(box)
		box.global_position = mid

		var look_target: Vector3 = target_pos + Vector3(0, 1.0, offset_z)
		box.look_at(look_target, Vector3.UP)

		active_fx.append(box)

	_check_hits(_get_enemy_center(), eff_idx)

func _get_effect_hit_radius(eff_idx: int) -> float:
	match eff_idx:
		0:
			return 3.0
		1:
			return 0.8
		2:
			return 4.0
		3:
			return 1.2
		4:
			return 2.2
		_:
			return 1.5

func _make_element_material(elem_idx: int, eff_idx: int, emissive: bool) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = ELEMENT_COLORS[elem_idx]
	if eff_idx == 0:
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
	var hit_radius: float = _get_effect_hit_radius(eff_idx)
	var hit_count: int = 0
	for child in enemy_container.get_children():
		if child is MeshInstance3D:
			var dist: float = child.global_position.distance_to(hit_origin)
			if dist <= hit_radius:
				hit_count += 1
				_flash_hit(child)

	result_label.text = "命中：%d 个敌人（范围 %.1f）" % [hit_count, hit_radius]

func _check_projectile_hit(proj_pos: Vector3, eff_idx: int) -> void:
	var hit_radius: float = _get_effect_hit_radius(eff_idx)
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
	projectile_targets.clear()

func _on_reset_pressed() -> void:
	clear_active_fx()
	combo_tried.clear()
	spell_count = 0
	_init_carrier()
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

	if not projectile_targets.is_empty():
		var done_targets: Array[int] = []
		for i in range(projectile_targets.size()):
			if i < active_fx.size():
				var fx: Node3D = active_fx[i]
				if is_instance_valid(fx):
					var dir: Vector3 = (projectile_targets[i] - fx.global_position).normalized()
					fx.global_position += dir * PROJECTILE_SPEED * delta
					if fx.global_position.distance_to(projectile_targets[i]) < 0.5:
						var eff_idx: int = effect_select.selected
						_check_projectile_hit(fx.global_position, eff_idx)
						fx.queue_free()
						done_targets.append(i)
		for idx in done_targets:
			projectile_targets[idx] = Vector3.ZERO
		projectile_targets = projectile_targets.filter(func(v): return v != Vector3.ZERO)
		active_fx = active_fx.filter(func(n): return is_instance_valid(n))

	if is_instance_valid(active_aoe_ring):
		var current_scale: float = active_aoe_ring.scale.x
		var new_scale: float = current_scale + AOE_EXPAND_SPEED * delta
		active_aoe_ring.scale = Vector3(new_scale, new_scale, new_scale)
		active_aoe_ring.global_position = aoe_origin

		var eff_idx: int = effect_select.selected
		var hit_radius: float = new_scale * _get_effect_hit_radius(eff_idx) / 1.5
		var hit_count: int = 0
		for child in enemy_container.get_children():
			if child is MeshInstance3D:
				var dist: float = child.global_position.distance_to(aoe_origin)
				if dist <= hit_radius:
					hit_count += 1
		result_label.text = "扩散范围：%.1f | 覆盖：%d 个敌人" % [hit_radius, hit_count]

		if new_scale >= AOE_MAX_RADIUS:
			active_aoe_ring.queue_free()
			active_aoe_ring = null