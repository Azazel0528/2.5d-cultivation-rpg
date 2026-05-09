extends Node3D

const MAX_SLOTS: int = 8
const PROJECTILE_SPEED: float = 5.0
const AOE_EXPAND_SPEED: float = 4.0
const AOE_MAX_RADIUS: float = 5.0
const CAMERA_OFFSET: Vector3 = Vector3(0, 8, 10)

const CARRIER_MAX_CHARGES: Dictionary = {0: 3, 1: 5, 2: 2}

const CORE_TYPE: Dictionary = {
	"ELEMENT": 0,
	"MODIFIER": 1
}

const ELEMENT_DATA: Array[Dictionary] = [
	{"name": "金", "color": Color(0.95, 0.8, 0.1), "type": 0},
	{"name": "木", "color": Color(0.2, 0.7, 0.25), "type": 0},
	{"name": "水", "color": Color(0.15, 0.4, 0.95), "type": 0},
	{"name": "火", "color": Color(0.95, 0.25, 0.15), "type": 0},
	{"name": "土", "color": Color(0.55, 0.35, 0.15), "type": 0}
]

const MODIFIER_DATA: Array[Dictionary] = [
	{"name": "强力", "instances": 1, "size_mult": 1.8, "hit_radius": 3.0},
	{"name": "节能", "instances": 1, "size_mult": 0.7, "hit_radius": 0.8},
	{"name": "广泛", "instances": 1, "size_mult": 1.5, "hit_radius": 4.0},
	{"name": "三重", "instances": 3, "size_mult": 0.6, "hit_radius": 1.2},
	{"name": "双重", "instances": 2, "size_mult": 1.3, "hit_radius": 2.2},
	{"name": "长条", "form": 0},
	{"name": "散发", "form": 1},
	{"name": "聚焦", "form": 2},
	{"name": "弹道", "form": 3},
	{"name": "广域", "form": 4}
]

var slots: Array[Dictionary] = []
var queue_position: int = 0
var charges: int = 0
var spell_count: int = 0
var history: Array[String] = []
var active_fx: Array[Node3D] = []
var active_projectile: MeshInstance3D = null
var active_aoe_ring: MeshInstance3D = null
var projectile_targets: Array[Vector3] = []
var aoe_origin: Vector3 = Vector3.ZERO
var selected_repo: Dictionary = {}

@onready var slot_container: HBoxContainer = $CanvasLayer/TopPanel/SlotContainer
@onready var carrier_select: OptionButton = $CanvasLayer/TopPanel/CarrierSelect
@onready var charge_label: Label = $CanvasLayer/TopPanel/ChargeLabel
@onready var fire_button: Button = $CanvasLayer/TopPanel/FireButton
@onready var element_container: HBoxContainer = $CanvasLayer/LeftPanel/ElementContainer
@onready var effect_container: HBoxContainer = $CanvasLayer/LeftPanel/EffectContainer
@onready var last_spell_label: Label = $CanvasLayer/RightPanel/LastSpellLabel
@onready var result_label: Label = $CanvasLayer/RightPanel/ResultLabel
@onready var history_label: Label = $CanvasLayer/RightPanel/HistoryLabel
@onready var fx_container: Node3D = $SpellFXContainer
@onready var enemy_container: Node3D = $EnemyContainer
@onready var player_marker: MeshInstance3D = $PlayerMarker
@onready var ground: MeshInstance3D = $Ground
@onready var camera_3d: Camera3D = $Camera3D
@onready var top_panel: Panel = $CanvasLayer/TopPanel

func _ready() -> void:
	_setup_materials()
	_init_camera()
	_build_repository()
	_build_slots()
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

	for i in range(MODIFIER_DATA.size()):
		var color: Color = Color(0.7, 0.7, 0.8)
		var btn: Button = _make_core_button(MODIFIER_DATA[i].name, color, "modifier", i)
		effect_container.add_child(btn)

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
	selected_repo = {"type": data_type, "index": data_idx}
	result_label.text = "已选择：" + _get_core_name(data_type, data_idx) + "，点击槽位放置"

func _get_core_name(data_type: String, data_idx: int) -> String:
	if data_type == "element":
		if data_idx >= 0 and data_idx < ELEMENT_DATA.size():
			return ELEMENT_DATA[data_idx].name
	elif data_type == "modifier":
		if data_idx >= 0 and data_idx < MODIFIER_DATA.size():
			return MODIFIER_DATA[data_idx].name
	return "未知"

func _build_slots() -> void:
	slots.clear()
	for i in range(MAX_SLOTS):
		slots.append({})
		var slot: ColorRect = ColorRect.new()
		slot.custom_minimum_size = Vector2(56, 56)
		slot.color = Color(0.2, 0.2, 0.25, 1)
		slot.mouse_entered.connect(_on_slot_hover.bind(i))
		slot.gui_input.connect(_on_slot_input.bind(i))
		slot_container.add_child(slot)

func _on_slot_hover(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= slots.size():
		return
	var slot: ColorRect = slot_container.get_child(slot_idx) as ColorRect
	if not slot:
		return
	
	if slots[slot_idx].is_empty():
		slot.color = Color(0.3, 0.3, 0.35, 1)
	else:
		slot.color = Color(0.4, 0.35, 0.3, 1)

func _on_slot_input(event: InputEvent, slot_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if not selected_repo.is_empty():
				_place_in_slot(slot_idx)

func _place_in_slot(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= slots.size():
		return
	
	slots[slot_idx] = selected_repo.duplicate()
	_update_slot_display(slot_idx)
	selected_repo.clear()
	result_label.text = "已放置"

func _update_slot_display(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= slots.size():
		return
	
	var slot: ColorRect = slot_container.get_child(slot_idx) as ColorRect
	if not slot:
		return
	
	var data: Dictionary = slots[slot_idx]
	
	for child in slot.get_children():
		child.queue_free()
	
	if data.is_empty():
		slot.color = Color(0.2, 0.2, 0.25, 1)
		return
	
	var data_type: String = data.get("type", "")
	var data_idx: int = data.get("index", -1)
	var name: String = _get_core_name(data_type, data_idx)
	var color: Color
	
	if data_type == "element":
		color = ELEMENT_DATA[data_idx].color
	else:
		color = Color(0.7, 0.7, 0.8)
	
	slot.color = color.darkened(0.4)
	
	var label: Label = Label.new()
	label.text = name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.add_theme_color_override("font_color", Color.WHITE)
	slot.add_child(label)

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

func _on_fire_pressed() -> void:
	if charges <= 0:
		result_label.text = "载体已耗尽！"
		return
	
	var first_element_idx: int = -1
	var first_element_pos: int = -1
	var current_modifiers: Array[Dictionary] = []
	var pending_modifiers: Array[Dictionary] = []
	
	var search_count: int = 0
	var start_pos: int = queue_position
	
	while search_count < slots.size():
		var i: int = (start_pos + search_count) % slots.size()
		search_count += 1
		
		var slot: Dictionary = slots[i]
		if slot.is_empty():
			continue
		
		var slot_type: String = slot.get("type", "")
		var slot_idx: int = slot.get("index", -1)
		
		if slot_type == "modifier":
			pending_modifiers.append(MODIFIER_DATA[slot_idx] if slot_idx >= 0 and slot_idx < MODIFIER_DATA.size() else {})
		
		elif slot_type == "element":
			first_element_idx = slot_idx
			first_element_pos = i
			current_modifiers = pending_modifiers.duplicate()
			break
	
	if first_element_idx < 0:
		result_label.text = "队列中无法术核心！"
		return
	
	charges -= 1
	_update_charge_display()
	
	var form_idx: int = 0
	var eff_idx: int = 0
	
	for mod in current_modifiers:
		if mod.has("form"):
			form_idx = mod.form
		if mod.has("instances"):
			eff_idx = current_modifiers.find(mod)
	
	_spawn_spell(first_element_idx, eff_idx, form_idx)
	
	var elem_name: String = ELEMENT_DATA[first_element_idx].name if first_element_idx >= 0 and first_element_idx < ELEMENT_DATA.size() else "?"
	var mod_count: int = current_modifiers.size()
	
	var prefix_mods: Array[String] = []
	var instance_count: int = 0
	
	for mod in current_modifiers:
		if mod.has("instances"):
			instance_count += mod.instances
		else:
			prefix_mods.append(mod.name)
	
	var spell_name: String
	if instance_count > 0:
		spell_name = "%s (%d重)" % [elem_name, instance_count + 1]
	else:
		if prefix_mods.is_empty():
			spell_name = elem_name
		else:
			spell_name = "%s(%s)" % [elem_name, "".join(prefix_mods)]
	
	last_spell_label.text = "上一法术：" + spell_name
	result_label.text = "命中：5 个敌人"
	
	history.append(spell_name)
	_update_history_display()
	
	queue_position = (first_element_pos + 1) % slots.size()

func _update_history_display() -> void:
	var text: String = "历史：\n"
	for h in history:
		text += "• " + h + "\n"
	history_label.text = text

func _spawn_spell(elem_idx: int, eff_idx: int, form_idx: int) -> void:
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
	var eff_data: Dictionary = MODIFIER_DATA[eff_idx] if eff_idx < MODIFIER_DATA.size() else MODIFIER_DATA[0]
	var instances: int = eff_data.get("instances", 1)
	var spread_angle: float = 0.15
	if instances > 1:
		spread_angle = 0.25 / (instances - 1)

	for inst in range(instances):
		var sphere: MeshInstance3D = MeshInstance3D.new()
		var sphere_mesh: SphereMesh = SphereMesh.new()
		sphere_mesh.material = _make_element_material(elem_idx)
		sphere.mesh = sphere_mesh
		sphere.scale = Vector3(0.35, 0.35, 0.35)

		var player_pos: Vector3 = player_marker.global_position
		var center_target: Vector3 = _get_enemy_center()

		fx_container.add_child(sphere)

		var offset_z: float = (inst - (instances - 1) * 0.5) * spread_angle
		var spawn_pos: Vector3 = player_pos + Vector3(0, 1.0, offset_z * 2.0)
		sphere.global_position = spawn_pos

		var target_pos: Vector3 = center_target + Vector3(0, 1.0, offset_z)
		projectile_targets.append(target_pos)
		active_fx.append(sphere)

func _spawn_scatter(elem_idx: int, eff_idx: int) -> void:
	var eff_data: Dictionary = MODIFIER_DATA[eff_idx] if eff_idx < MODIFIER_DATA.size() else MODIFIER_DATA[0]
	var instances: int = eff_data.get("instances", 1) * 3
	var fan_angle: float = 0.8

	for inst in range(instances):
		var sphere: MeshInstance3D = MeshInstance3D.new()
		var sphere_mesh: SphereMesh = SphereMesh.new()
		sphere_mesh.material = _make_element_material(elem_idx)
		sphere.mesh = sphere_mesh
		sphere.scale = Vector3(0.25, 0.25, 0.25)

		var player_pos: Vector3 = player_marker.global_position
		fx_container.add_child(sphere)
		sphere.global_position = player_pos + Vector3(0, 1.0, 0)

		var angle_t: float = (inst / float(instances - 1)) - 0.5 if instances > 1 else 0.0
		var target_offset: Vector3 = Vector3(8.0, 0, angle_t * fan_angle * 8.0)
		var target_pos: Vector3 = _get_enemy_center() + Vector3(0, 1.0, 0) + target_offset
		projectile_targets.append(target_pos)
		active_fx.append(sphere)

func _spawn_focused(elem_idx: int, eff_idx: int) -> void:
	var center_target: Vector3 = _get_enemy_center() + Vector3(0, 0.5, 0)
	var sphere: MeshInstance3D = MeshInstance3D.new()
	var sphere_mesh: SphereMesh = SphereMesh.new()
	sphere_mesh.material = _make_element_material(elem_idx)
	sphere.mesh = sphere_mesh
	sphere.scale = Vector3(0.8, 0.8, 0.8)
	fx_container.add_child(sphere)
	sphere.global_position = center_target
	active_fx.append(sphere)
	_flash_hit_at(center_target)

func _spawn_aoe(elem_idx: int, eff_idx: int) -> void:
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.05
	torus.outer_radius = 0.1
	torus.material = _make_element_material(elem_idx)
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

	var box: MeshInstance3D = MeshInstance3D.new()
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = Vector3(0.15, 0.15, length)
	box_mesh.material = _make_element_material(elem_idx)
	box.mesh = box_mesh

	var mid: Vector3 = (player_pos + target_pos) * 0.5 + Vector3(0, 1.0, 0)

	fx_container.add_child(box)
	box.global_position = mid
	box.look_at(target_pos + Vector3(0, 1.0, 0), Vector3.UP)
	active_fx.append(box)
	_flash_hit_at(target_pos)

func _make_element_material(elem_idx: int) -> StandardMaterial3D:
	var color: Color = Color(0.95, 0.8, 0.1)
	if elem_idx >= 0 and elem_idx < ELEMENT_DATA.size():
		color = ELEMENT_DATA[elem_idx].color
	
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color * 0.4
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

func _flash_hit_at(pos: Vector3) -> void:
	for child in enemy_container.get_children():
		if child is MeshInstance3D:
			var dist: float = child.global_position.distance_to(pos)
			if dist <= 2.0:
				_flash_hit(child)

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
	queue_position = 0
	for i in range(slots.size()):
		slots[i] = {}
		_update_slot_display(i)
	charges = CARRIER_MAX_CHARGES[carrier_select.selected if carrier_select.selected >= 0 else 0]
	_update_charge_display()
	history.clear()
	last_spell_label.text = "上一法术：-"
	result_label.text = "命中：-"
	history_label.text = "历史："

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
						_flash_hit_at(fx.global_position)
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

		if new_scale >= AOE_MAX_RADIUS:
			active_aoe_ring.queue_free()
			active_aoe_ring = null
