extends Node3D

const GRID_HALF: int = 5
const GRID_SIZE: int = GRID_HALF * 2
const CELL_SIZE: float = 1.0
const AURA_RADIUS: float = 3.0
const AURA_BONUS: float = 0.2
const CAMERA_OFFSET: Vector3 = Vector3(0, 8, 8)
const PAN_SPEED: float = 8.0

enum BuildingType { NONE, FURNACE, TABLE, STORAGE }

const BUILDING_DATA: Array[Dictionary] = [
	{"name": "丹炉", "color": Color(0.95, 0.3, 0.2), "bonus": 0.3, "size": Vector2i(1, 1), "texture": ""},
	{"name": "炼器台", "color": Color(0.2, 0.4, 0.95), "bonus": 0.2, "size": Vector2i(1, 3), "texture": "res://assets/test/zhanweifusucai.png"},
	{"name": "仓库", "color": Color(0.5, 0.35, 0.15), "bonus": 0.1, "size": Vector2i(2, 2), "texture": ""}
]

var grid: Array[Array] = []
var building_instances: Array = []
var selected_tool: int = BuildingType.FURNACE
var selected_rotated: bool = false
var active_buttons: Array[Button] = []

@onready var ground: MeshInstance3D = $Ground
@onready var tree_core: MeshInstance3D = $TreeCore
@onready var aura_ring: MeshInstance3D = $AuraRing
@onready var hover_highlight: MeshInstance3D = $HoverHighlight
@onready var grid_lines: Node3D = $GridLines
@onready var buildings_3d: Node3D = $Buildings3D
@onready var building_palette: HBoxContainer = $CanvasLayer/TopPanel/BuildingPalette
@onready var bonus_label: Label = $CanvasLayer/TopPanel/BonusLabel
@onready var result_label: Label = $CanvasLayer/TopPanel/ResultLabel
@onready var camera_3d: Camera3D = $Camera3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var rotation_label: Label = $CanvasLayer/TopPanel/RotationLabel

func _ready() -> void:
	_setup_materials()
	_init_grid()
	_build_palette()
	_build_grid_lines()
	_update_bonus_display()
	_update_rotation_label()
	$CanvasLayer/TopPanel/ResetButton.pressed.connect(_on_reset_pressed)

func _setup_materials() -> void:
	var ground_mat: StandardMaterial3D = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.3, 0.32, 0.35)
	ground_mat.metallic = 0.0
	ground_mat.roughness = 1.0
	ground.material_override = ground_mat

	var tree_mat: StandardMaterial3D = StandardMaterial3D.new()
	tree_mat.albedo_color = Color(0.15, 0.65, 0.2)
	tree_mat.metallic = 0.0
	tree_mat.roughness = 0.6
	tree_core.material_override = tree_mat

	var aura_mat: StandardMaterial3D = StandardMaterial3D.new()
	aura_mat.albedo_color = Color(0.1, 0.8, 0.3, 0.35)
	aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura_mat.metallic = 0.0
	aura_mat.roughness = 0.5
	aura_mat.emission_enabled = true
	aura_mat.emission = Color(0.1, 0.8, 0.3) * 0.3
	aura_ring.material_override = aura_mat

	var hover_mat: StandardMaterial3D = StandardMaterial3D.new()
	hover_mat.albedo_color = Color(1.0, 0.9, 0.2, 0.4)
	hover_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hover_mat.metallic = 0.0
	hover_mat.roughness = 0.5
	hover_highlight.material_override = hover_mat

func _init_grid() -> void:
	grid.clear()
	for x in range(GRID_SIZE):
		var row: Array = []
		for z in range(GRID_SIZE):
			row.append(-1)
		grid.append(row)

func _build_palette() -> void:
	active_buttons.clear()

	for i in range(BUILDING_DATA.size()):
		var btn: Button = _make_palette_button(BUILDING_DATA[i].name, BUILDING_DATA[i].color, i)
		building_palette.add_child(btn)
		active_buttons.append(btn)

	var demolish_btn: Button = _make_palette_button("拆除", Color(0.6, 0.2, 0.2), -1)
	building_palette.add_child(demolish_btn)
	active_buttons.append(demolish_btn)

	_update_button_states(0)

func _make_palette_button(text: String, color: Color, type_idx: int) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(48, 32)
	btn.pressed.connect(_on_palette_selected.bind(type_idx))

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color.darkened(0.3)
	style.border_width_bottom = 3
	style.border_color = color
	style.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", style)

	var hover_style: StyleBoxFlat = style.duplicate()
	hover_style.bg_color = color.darkened(0.1)
	btn.add_theme_stylebox_override("hover", hover_style)

	return btn

func _on_palette_selected(type_idx: int) -> void:
	if type_idx >= 0 and type_idx < BUILDING_DATA.size():
		selected_tool = type_idx + 1
	else:
		selected_tool = -1
	selected_rotated = false
	_update_button_states(type_idx)
	_update_rotation_label()

func _update_button_states(active_idx: int) -> void:
	for i in range(active_buttons.size()):
		var btn: Button = active_buttons[i]
		var style: StyleBoxFlat = btn.get_theme_stylebox("normal").duplicate()
		if i == active_idx:
			style.bg_color = style.border_color.lightened(0.2)
		else:
			style.bg_color = style.border_color.darkened(0.3)
		btn.add_theme_stylebox_override("normal", style)

func _build_grid_lines() -> void:
	var line_mat: StandardMaterial3D = StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.5, 0.5, 0.6)
	line_mat.metallic = 0.0
	line_mat.roughness = 0.5

	for x in range(-GRID_HALF, GRID_HALF + 1):
		var line_x: MeshInstance3D = MeshInstance3D.new()
		var box_x: BoxMesh = BoxMesh.new()
		box_x.size = Vector3(0.05, 0.01, GRID_SIZE * CELL_SIZE)
		box_x.material = line_mat
		line_x.mesh = box_x
		line_x.position = Vector3(x * CELL_SIZE, 0.01, 0)
		grid_lines.add_child(line_x)

	for z in range(-GRID_HALF, GRID_HALF + 1):
		var line_z: MeshInstance3D = MeshInstance3D.new()
		var box_z: BoxMesh = BoxMesh.new()
		box_z.size = Vector3(GRID_SIZE * CELL_SIZE, 0.01, 0.05)
		box_z.material = line_mat
		line_z.mesh = box_z
		line_z.position = Vector3(0, 0.01, z * CELL_SIZE)
		grid_lines.add_child(line_z)

func _get_footprint(ox: int, oz: int, size: Vector2i, rotated: bool) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var w: int = size.x if not rotated else size.y
	var h: int = size.y if not rotated else size.x
	for x in range(w):
		for z in range(h):
			cells.append(Vector2i(ox + x, oz + z))
	return cells

func _footprint_center(ox: int, oz: int, size: Vector2i, rotated: bool) -> Vector3:
	var w: int = size.x if not rotated else size.y
	var h: int = size.y if not rotated else size.x
	var cx: float = (ox + (w - 1) * 0.5 - GRID_HALF + 0.5) * CELL_SIZE
	var cz: float = (oz + (h - 1) * 0.5 - GRID_HALF + 0.5) * CELL_SIZE
	return Vector3(cx, 0.3, cz)

func _footprint_box_size(size: Vector2i, rotated: bool) -> Vector3:
	var w: int = size.x if not rotated else size.y
	var h: int = size.y if not rotated else size.x
	var dim_x: float = max(0.85, w * CELL_SIZE - 0.15)
	var dim_z: float = max(0.85, h * CELL_SIZE - 0.15)
	return Vector3(dim_x, 0.5, dim_z)

func _can_place_at(ox: int, oz: int, size: Vector2i, rotated: bool) -> bool:
	var footprint: Array[Vector2i] = _get_footprint(ox, oz, size, rotated)
	for cell in footprint:
		if cell.x < 0 or cell.x >= GRID_SIZE or cell.y < 0 or cell.y >= GRID_SIZE:
			return false
		if grid[cell.x][cell.y] != -1:
			return false
		if cell.x == GRID_HALF and cell.y == GRID_HALF:
			return false
	return true

func _is_in_aura(gx: int, gz: int) -> bool:
	var center_x: float = GRID_HALF - 0.5
	var center_z: float = GRID_HALF - 0.5
	var dist: float = Vector2(gx - center_x, gz - center_z).length() * CELL_SIZE
	return dist <= AURA_RADIUS

func _on_ground_click(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	_place_at_screen(event.position)

func _place_at_screen(screen_pos: Vector2) -> void:
	var from: Vector3 = camera_3d.project_ray_origin(screen_pos)
	var normal: Vector3 = camera_3d.project_ray_normal(screen_pos)

	if normal.y > -0.01:
		return

	var t: float = -from.y / normal.y
	if t <= 0:
		return

	var hit: Vector3 = from + normal * t
	var grid_pos: Vector2i = _world_to_grid(hit)

	if selected_tool == -1:
		_remove_building_at(grid_pos.x, grid_pos.y)
	elif selected_tool >= 1:
		_place_building(grid_pos.x, grid_pos.y, selected_tool, selected_rotated)

func _world_to_grid(pos: Vector3) -> Vector2i:
	var gx: int = floori(pos.x / CELL_SIZE + GRID_HALF)
	var gz: int = floori(pos.z / CELL_SIZE + GRID_HALF)
	return Vector2i(clampi(gx, 0, GRID_SIZE - 1), clampi(gz, 0, GRID_SIZE - 1))

func _place_building(ox: int, oz: int, type: int, rotated: bool) -> void:
	var data: Dictionary = BUILDING_DATA[type - 1]
	var size: Vector2i = data.size

	if not _can_place_at(ox, oz, size, rotated):
		result_label.text = "无法在该位置建造！"
		return

	var instance_id: int = building_instances.size()
	var footprint: Array[Vector2i] = _get_footprint(ox, oz, size, rotated)
	for cell in footprint:
		grid[cell.x][cell.y] = instance_id

	var center: Vector3 = _footprint_center(ox, oz, size, rotated)
	var box_size: Vector3 = _footprint_box_size(size, rotated)

	var quad: MeshInstance3D = MeshInstance3D.new()
	var quad_mesh: QuadMesh = QuadMesh.new()
	quad_mesh.size = Vector2(box_size.x, box_size.z)

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.metallic = 0.0
	mat.roughness = 0.6

	if data.texture != "" and ResourceLoader.exists(data.texture):
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = load(data.texture)
	else:
		mat.albedo_color = data.color

	quad_mesh.material = mat
	quad.mesh = quad_mesh

	center.y = 0.5
	quad.position = center
	buildings_3d.add_child(quad)

	building_instances.append({
		"type": type,
		"origin_x": ox,
		"origin_z": oz,
		"rotated": rotated,
		"mesh": quad
	})

	_update_bonus_display()
	result_label.text = "已放置：%s" % data.name

func _remove_building_at(gx: int, gz: int) -> void:
	if gx < 0 or gx >= GRID_SIZE or gz < 0 or gz >= GRID_SIZE:
		return

	var instance_id: int = grid[gx][gz]
	if instance_id < 0:
		return

	var inst: Dictionary = building_instances[instance_id]
	var data: Dictionary = BUILDING_DATA[inst.type - 1]
	var footprint: Array[Vector2i] = _get_footprint(inst.origin_x, inst.origin_z, data.size, inst.rotated)
	for cell in footprint:
		grid[cell.x][cell.y] = -1

	inst.mesh.queue_free()
	building_instances[instance_id] = null

	_update_bonus_display()
	result_label.text = "已拆除"

func _update_bonus_display() -> void:
	var bonus_count: int = 0
	var total_bonus: float = 0.0
	var total: int = 0

	for inst in building_instances:
		if inst == null:
			continue
		total += 1
		var data: Dictionary = BUILDING_DATA[inst.type - 1]
		var footprint: Array[Vector2i] = _get_footprint(inst.origin_x, inst.origin_z, data.size, inst.rotated)
		var in_aura: bool = false
		for cell in footprint:
			if _is_in_aura(cell.x, cell.y):
				in_aura = true
				break
		if in_aura:
			bonus_count += 1
			total_bonus += data.bonus

	bonus_label.text = "灵气加成：%d 建筑 × 20%% = %.0f%% 效率" % [bonus_count, total_bonus * 100]
	result_label.text = "建筑数：%d（灵气内 %d）" % [total, bonus_count]

func _on_reset_pressed() -> void:
	for child in buildings_3d.get_children():
		child.queue_free()
	building_instances.clear()
	_init_grid()
	_selected_to_furnace()
	_update_bonus_display()

func _selected_to_furnace() -> void:
	selected_tool = BuildingType.FURNACE
	selected_rotated = false
	_update_button_states(0)
	_update_rotation_label()

func _update_rotation_label() -> void:
	if selected_tool >= 1 and selected_tool <= BUILDING_DATA.size():
		var data: Dictionary = BUILDING_DATA[selected_tool - 1]
		var s: Vector2i = data.size
		if not selected_rotated:
			rotation_label.text = "[R] %d×%d" % [s.x, s.y]
		else:
			rotation_label.text = "[R] %d×%d" % [s.y, s.x]
	else:
		rotation_label.text = ""

func _process(delta: float) -> void:
	_handle_wasd(delta)
	_update_camera()
	_handle_mouse_hover()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_R and event.pressed and not event.echo:
		if selected_tool >= 1:
			selected_rotated = not selected_rotated
			_update_rotation_label()

func _handle_wasd(delta: float) -> void:
	var move: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W): move.y -= 1
	if Input.is_key_pressed(KEY_S): move.y += 1
	if Input.is_key_pressed(KEY_A): move.x -= 1
	if Input.is_key_pressed(KEY_D): move.x += 1
	if move.length() > 0:
		move = move.normalized()
		var basis: Basis = camera_3d.global_transform.basis
		var world_right: Vector3 = Vector3(basis.x.x, 0.0, basis.x.z).normalized()
		var world_forward: Vector3 = Vector3(basis.z.x, 0.0, basis.z.z).normalized()
		var world_move: Vector3 = world_right * move.x + world_forward * move.y
		camera_center += world_move * PAN_SPEED * delta

var camera_center: Vector3 = Vector3.ZERO

func _update_camera() -> void:
	camera_3d.global_position = camera_center + CAMERA_OFFSET

func _handle_mouse_hover() -> void:
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var from: Vector3 = camera_3d.project_ray_origin(mouse_pos)
	var normal: Vector3 = camera_3d.project_ray_normal(mouse_pos)

	if normal.y > -0.01:
		hover_highlight.visible = false
		return

	var t: float = -from.y / normal.y
	if t <= 0:
		hover_highlight.visible = false
		return

	var hit: Vector3 = from + normal * t
	var grid_pos: Vector2i = _world_to_grid(hit)

	if selected_tool >= 1:
		var data: Dictionary = BUILDING_DATA[selected_tool - 1]
		var size: Vector2i = data.size
		var center: Vector3 = _footprint_center(grid_pos.x, grid_pos.y, size, selected_rotated)
		var box_size: Vector3 = _footprint_box_size(size, selected_rotated)

		var box_mesh: BoxMesh = hover_highlight.mesh
		box_mesh.size = box_size
		center.y = 0.03
		hover_highlight.global_position = center

		if _can_place_at(grid_pos.x, grid_pos.y, size, selected_rotated):
			hover_highlight.material_override.albedo_color = Color(1.0, 0.9, 0.2, 0.4)
		else:
			hover_highlight.material_override.albedo_color = Color(1.0, 0.2, 0.2, 0.4)

		hover_highlight.visible = true
	else:
		var world_pos: Vector3 = _grid_to_world(grid_pos.x, grid_pos.y)
		world_pos.y = 0.03
		var box_mesh: BoxMesh = hover_highlight.mesh
		box_mesh.size = Vector3(0.9, 0.05, 0.9)
		hover_highlight.global_position = world_pos
		hover_highlight.material_override.albedo_color = Color(1.0, 0.9, 0.2, 0.4)
		hover_highlight.visible = true

func _grid_to_world(gx: int, gz: int) -> Vector3:
	var wx: float = (gx - GRID_HALF + 0.5) * CELL_SIZE
	var wz: float = (gz - GRID_HALF + 0.5) * CELL_SIZE
	return Vector3(wx, 0.3, wz)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_on_ground_click(event)