extends Node3D

const PROJECTILE_SPEED: float = 5.0
const AOE_EXPAND_SPEED: float = 4.0
const AOE_MAX_RADIUS: float = 5.0
const CAMERA_OFFSET: Vector3 = Vector3(0, 8, 10)

const CARRIER_MAX_CHARGES: Dictionary = {0: 3, 1: 5, 2: 2}

const ELEMENT_DATA: Array[Dictionary] = [
	{"name": "金", "color": Color(0.95, 0.8, 0.1)},
	{"name": "木", "color": Color(0.2, 0.7, 0.25)},
	{"name": "水", "color": Color(0.15, 0.4, 0.95)},
	{"name": "火", "color": Color(0.95, 0.25, 0.15)},
	{"name": "土", "color": Color(0.55, 0.35, 0.15)}
]

const EFFECT_DATA: Array[Dictionary] = [
	{"name": "强力", "instances": 1, "size_mult": 1.8, "hit_radius": 3.0},
	{"name": "节能", "instances": 1, "size_mult": 0.7, "hit_radius": 0.8},
	{"name": "广泛", "instances": 1, "size_mult": 1.5, "hit_radius": 4.0},
	{"name": "三重", "instances": 3, "size_mult": 0.6, "hit_radius": 1.2},
	{"name": "双重", "instances": 2, "size_mult": 1.3, "hit_radius": 2.2}
]

const FORM_DATA: Array[Dictionary] = [
	{"name": "长条", "type": 0},
	{"name": "散发", "type": 1},
	{"name": "聚焦", "type": 2},
	{"name": "弹道", "type": 3},
	{"name": "广域扩散", "type": 4}
]

var slot_element: int = -1
var slot_effect: int = -1
var slot_form: int = -1
var charges: int = 0
var combo_tried: Array = []
var spell_count: int = 0
var active_fx: Array[Node3D] = []
var active_projectile: MeshInstance3D = null
var active_aoe_ring: MeshInstance3D = null
var projectile_targets: Array[Vector3] = []
var aoe_origin: Vector3 = Vector3.ZERO
var drag_data: Dictionary = {}

@onready var carrier_select: OptionButton = $CanvasLayer/LeftPanel/CarrierSelect
@onready var charge_bar_fill: ColorRect = $CanvasLayer/LeftPanel/ChargeBarFill
@onready var charge_bar_bg: ColorRect = $CanvasLayer/LeftPanel/ChargeBarBg
@onready var charge_label: Label = $CanvasLayer/LeftPanel/ChargeLabel
@onready var combo_label: Label = $CanvasLayer/LeftPanel/ComboLabel
@onready var last_spell_label: Label = $CanvasLayer/LeftPanel/LastSpellLabel
@onready var result_label: Label = $CanvasLayer/LeftPanel/ResultLabel
@onready var fire_button: Button = $CanvasLayer/LeftPanel/FireButton
@onready var slot1_content: Label = $CanvasLayer/LeftPanel/CarrierSlot1/Slot1Content
@onready var slot2_content: Label = $CanvasLayer/LeftPanel/CarrierSlot2/Slot2Content
@onready var slot3_content: Label = $CanvasLayer/LeftPanel/CarrierSlot3/Slot3Content
@onready var element_container: HBoxContainer = $CanvasLayer/RightPanel/ElementContainer
@onready var effect_container: HBoxContainer = $CanvasLayer/RightPanel/EffectContainer
@onready var form_container: HBoxContainer = $CanvasLayer/RightPanel/FormContainer
@onready var fx_container: Node3D = $SpellFXContainer
@onready var enemy_container: Node3D = $EnemyContainer
@onready var player_marker: MeshInstance3D = $PlayerMarker
@onready var ground: MeshInstance3D = $Ground
@onready var camera_3d: Camera3D = $Camera3D
@onready var left_panel: Panel = $CanvasLayer/LeftPanel
@onready var right_panel: Panel = $CanvasLayer/RightPanel

func _ready() -> void:
	_setup_materials()
	_init_camera()
	_build_repository()
	_init_carrier()
	fire_button.pressed.connect(_on_fire_pressed)
	$CanvasLayer/LeftPanel/ResetButton.pressed.connect(_on_reset_pressed)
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
	ground.material_override = ground_mat

func _init_camera() -> void:
	_update_camera_position()

func _update_camera_position() -> void:
	camera_3d.global_position = player_marker.global_position + CAMERA_OFFSET
	camera_3d.look_at(player_marker.global_position, Vector3.UP)

func _build_repository() -> void:
	for i in range(ELEMENT_DATA.size()):
		var btn: Button = _make_core_button(ELEMENT_DATA[i].name, ELEMENT_DATA[i].color, "element", i)
		element_container.add_child(btn)

	for i in range(EFFECT_DATA.size()):
		var color: Color = Color(0.7, 0.7, 0.8)
		var btn: Button = _make_core_button(EFFECT_DATA[i].name, color, "effect", i)
		effect_container.add_child(btn)

	for i in range(FORM_DATA.size()):
		var color: Color = Color(0.6, 0.6, 0.9)
		var btn: Button = _make_core_button(FORM_DATA[i].name, color, "form", i)
		form_container.add_child(btn)

func _make_core_button(text: String, color: Color, data_type: String, data_idx: int) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(40, 32)
	btn.pressed.connect(_on_repo_button_pressed.bind(data_type, data_idx))
	
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color.darkened(0.3)
	style.border_width_bottom = 3
	style.border_color = color
	style.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", style)
	
	var hover_style: StyleBoxFlat = style.duplicate()
	hover_style.bg_color = color.darkened(0.1)
	btn.add_theme_stylebox_override("hover", hover_style)
	
	var pressed_style: StyleBoxFlat = style.duplicate()
	pressed_style.bg_color = color
	btn.add_theme_stylebox_override("pressed", pressed_style)
	
	return btn

func _on_repo_button_pressed(data_type: String, data_idx: int) -> void:
	drag_data = {"type": data_type, "index": data_idx}
	_show_drop_indicators()

func _show_drop_indicators() -> void:
	pass

func _init_carrier() -> void:
	var idx: int = carrier_select.selected
	if idx < 0:
		idx = 0
	charges = CARRIER_MAX_CHARGES[idx]
	_update_charge_display()

func _on_carrier_changed(idx: int) -> void:
	if idx < 0:
		idx = 0
	charges = CARRIER_MAX_CHARGES[idx]
	_update_charge_display()

func _update_charge_display() -> void:
	var idx: int = carrier_select.selected
	if idx < 0:
		idx = 0
	var max_c: int = CARRIER_MAX_CHARGES[idx]
	charge_label.text = "剩余：%d / %d 次" % [charges, max_c]
	if charge_bar_bg:
		var max_width: float = charge_bar_bg.offset_right - charge_bar_bg.offset_left
		var fill_width: float = max_width * (float(charges) / float(max_c))
		charge_bar_fill.offset_right = charge_bar_fill.offset_left + fill_width

func _update_slot_display() -> void:
	if slot_element >= 0 and slot_element < ELEMENT_DATA.size():
		slot1_content.text = ELEMENT_DATA[slot_element].name
	else:
		slot1_content.text = "空"
	
	if slot_effect >= 0 and slot_effect < EFFECT_DATA.size():
		slot2_content.text = EFFECT_DATA[slot_effect].name
	else:
		slot2_content.text = "空"
	
	if slot_form >= 0 and slot_form < FORM_DATA.size():
		slot3_content.text = FORM_DATA[slot_form].name
	else:
		slot3_content.text = "空"
	
	if slot_element >= 0 and slot_element < ELEMENT_DATA.size():
		var color: Color = ELEMENT_DATA[slot_element].color
		slot1_content.add_theme_color_override("font_color", color)
	
	if slot_effect >= 0 and slot_effect < EFFECT_DATA.size():
		var color: Color = Color(0.7, 0.7, 0.8)
		slot2_content.add_theme_color_override("font_color", color)

func _get_control_at_mouse() -> Control:
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var left_rect: Rect2 = Rect2(left_panel.global_position, left_panel.size)
	var right_rect: Rect2 = Rect2(right_panel.global_position, right_panel.size)
	
	if left_rect.has_point(mouse_pos):
		var local_pos: Vector2 = mouse_pos - left_panel.global_position
		if local_pos.x >= 16 and local_pos.x <= 76 and local_pos.y >= 80 and local_pos.y <= 140:
			return $CanvasLayer/LeftPanel/CarrierSlot1
		elif local_pos.x >= 96 and local_pos.x <= 156 and local_pos.y >= 80 and local_pos.y <= 140:
			return $CanvasLayer/LeftPanel/CarrierSlot2
		elif local_pos.x >= 176 and local_pos.x <= 244 and local_pos.y >= 80 and local_pos.y <= 140:
			return $CanvasLayer/LeftPanel/CarrierSlot3
	return null

func _on_fire_pressed() -> void:
	if slot_element < 0 or slot_effect < 0 or slot_form < 0:
		result_label.text = "请先拖拽核心填满三个槽位！"
		return
	
	if slot_element >= ELEMENT_DATA.size() or slot_effect >= EFFECT_DATA.size() or slot_form >= FORM_DATA.size():
		result_label.text = "槽位数据异常！"
		return
	
	if charges <= 0:
		result_label.text = "载体已耗尽！重置获取新载体"
		return

	var elem_idx: int = slot_element
	var eff_idx: int = slot_effect
	var form_idx: int = slot_form

	var combo_key: String = "%d-%d-%d" % [elem_idx, eff_idx, form_idx]
	if combo_key not in combo_tried:
		combo_tried.append(combo_key)
	spell_count += 1

	var combo_name: String = "%s·%s·%s" % [
		ELEMENT_DATA[elem_idx].name,
		EFFECT_DATA[eff_idx].name,
		FORM_DATA[form_idx].name
	]
	last_spell_label.text = "上一法术：" + combo_name
	combo_label.text = "已尝试：%d 种组合 | 发射：%d 次" % [combo_tried.size(), spell_count]

	charges -= 1
	_update_charge_display()

	clear_active_fx()
	match FORM_DATA[form_idx].type:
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
	var eff_data: Dictionary = EFFECT_DATA[eff_idx]
	var instances: int = eff_data.instances
	var spread_angle: float = 0.15
	if instances > 1:
		spread_angle = 0.25 / (instances - 1)

	for inst in range(instances):
		var sphere: MeshInstance3D = MeshInstance3D.new()
		var sphere_mesh: SphereMesh = SphereMesh.new()
		sphere_mesh.material = _make_element_material(elem_idx, eff_idx, true)
		sphere.mesh = sphere_mesh
		sphere.scale = Vector3(eff_data.size_mult * 0.35, eff_data.size_mult * 0.35, eff_data.size_mult * 0.35)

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

func _spawn_scatter(elem_idx: int, eff_idx: int) -> void:
	var eff_data: Dictionary = EFFECT_DATA[eff_idx]
	var instances: int = eff_data.instances * 3
	var fan_angle: float = 0.8

	for inst in range(instances):
		var sphere: MeshInstance3D = MeshInstance3D.new()
		var sphere_mesh: SphereMesh = SphereMesh.new()
		sphere_mesh.material = _make_element_material(elem_idx, eff_idx, true)
		sphere.mesh = sphere_mesh
		sphere.scale = Vector3(eff_data.size_mult * 0.25, eff_data.size_mult * 0.25, eff_data.size_mult * 0.25)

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
	var eff_data: Dictionary = EFFECT_DATA[eff_idx]
	var center_target: Vector3 = _get_enemy_center() + Vector3(0, 0.5, 0)
	var instances: int = eff_data.instances

	for inst in range(instances):
		var sphere: MeshInstance3D = MeshInstance3D.new()
		var sphere_mesh: SphereMesh = SphereMesh.new()
		sphere_mesh.material = _make_element_material(elem_idx, eff_idx, true)
		sphere.mesh = sphere_mesh
		sphere.scale = Vector3(eff_data.size_mult * 0.8, eff_data.size_mult * 0.8, eff_data.size_mult * 0.8)

		fx_container.add_child(sphere)
		var offset: Vector3 = Vector3((inst - (instances - 1) * 0.5) * 0.5, 0, (inst - (instances - 1) * 0.5) * 0.5)
		sphere.global_position = center_target + offset
		active_fx.append(sphere)

	var hit_count: int = 0
	for child in enemy_container.get_children():
		if child is MeshInstance3D:
			var dist: float = child.global_position.distance_to(center_target)
			if dist <= eff_data.hit_radius:
				hit_count += 1
				_flash_hit(child)

	result_label.text = "聚焦命中：%d 个敌人（范围 %.1f）" % [hit_count, eff_data.hit_radius]

func _spawn_aoe(elem_idx: int, eff_idx: int) -> void:
	var eff_data: Dictionary = EFFECT_DATA[eff_idx]
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.05
	torus.outer_radius = eff_data.size_mult * 0.1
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
	var eff_data: Dictionary = EFFECT_DATA[eff_idx]
	var player_pos: Vector3 = player_marker.global_position
	var target_pos: Vector3 = _get_enemy_center()
	var length: float = player_pos.distance_to(target_pos) + 2.0
	var instances: int = eff_data.instances
	var spread: float = 0.3

	for inst in range(instances):
		var box: MeshInstance3D = MeshInstance3D.new()
		var box_mesh: BoxMesh = BoxMesh.new()
		var width: float = eff_data.size_mult * 0.15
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

func _make_element_material(elem_idx: int, eff_idx: int, emissive: bool) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = ELEMENT_DATA[elem_idx].color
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
	var eff_data: Dictionary = EFFECT_DATA[eff_idx]
	var hit_radius: float = eff_data.hit_radius
	var hit_count: int = 0
	for child in enemy_container.get_children():
		if child is MeshInstance3D:
			var dist: float = child.global_position.distance_to(hit_origin)
			if dist <= hit_radius:
				hit_count += 1
				_flash_hit(child)
	result_label.text = "命中：%d 个敌人（范围 %.1f）" % [hit_count, hit_radius]

func _check_projectile_hit(proj_pos: Vector3, eff_idx: int) -> void:
	var eff_data: Dictionary = EFFECT_DATA[eff_idx]
	var hit_count: int = 0
	for child in enemy_container.get_children():
		if child is MeshInstance3D:
			var dist: float = child.global_position.distance_to(proj_pos)
			if dist <= eff_data.hit_radius:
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
	slot_element = -1
	slot_effect = -1
	slot_form = -1
	_update_slot_display()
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
	_handle_drag_drop()
	
	if slot_effect < 0 or slot_effect >= EFFECT_DATA.size():
		return
	
	if not projectile_targets.is_empty():
		var done_targets: Array[int] = []
		for i in range(projectile_targets.size()):
			if i < active_fx.size():
				var fx: Node3D = active_fx[i]
				if is_instance_valid(fx):
					var dir: Vector3 = (projectile_targets[i] - fx.global_position).normalized()
					fx.global_position += dir * PROJECTILE_SPEED * delta
					if fx.global_position.distance_to(projectile_targets[i]) < 0.5:
						var eff_idx: int = slot_effect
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

		if slot_effect >= 0 and slot_effect < EFFECT_DATA.size():
			var eff_idx: int = slot_effect
			var hit_radius: float = new_scale * EFFECT_DATA[eff_idx].hit_radius / 1.5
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

func _handle_drag_drop() -> void:
	if drag_data.is_empty():
		return
	
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var left_rect: Rect2 = Rect2(left_panel.global_position, left_panel.size)
	
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if left_rect.has_point(mouse_pos):
			var local_y: float = mouse_pos.y - left_panel.global_position.y
			if local_y >= 80 and local_y <= 140:
				var local_x: float = mouse_pos.x - left_panel.global_position.x
				if local_x >= 16 and local_x <= 76:
					_drop_on_slot(0)
				elif local_x >= 96 and local_x <= 156:
					_drop_on_slot(1)
				elif local_x >= 176 and local_x <= 244:
					_drop_on_slot(2)
	else:
		if not drag_data.is_empty():
			drag_data.clear()

func _drop_on_slot(slot_idx: int) -> void:
	if drag_data.is_empty():
		return
	
	var data_type: String = drag_data.type
	var data_idx: int = drag_data.index
	
	match slot_idx:
		0:
			if data_type == "element":
				slot_element = data_idx
		1:
			if data_type == "effect":
				slot_effect = data_idx
		2:
			if data_type == "form":
				slot_form = data_idx
	
	_update_slot_display()
	drag_data.clear()