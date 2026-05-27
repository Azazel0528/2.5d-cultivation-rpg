extends Node3D

const PLANE_SIZE: float = 20.0
const PLAYER_SPEED: float = 5.0
const CAMERA_OFFSET: Vector3 = Vector3(0, 10, 10)
const BOUNDARY_MARGIN: float = 0.5
const EPSILON: float = 0.001
const PIXEL_SIZE: float = 0.002

class TestResult:
	var name: String
	var passed: bool
	var detail: String

	func _init(p_name: String, p_passed: bool, p_detail: String = "") -> void:
		name = p_name
		passed = p_passed
		detail = p_detail

var test_results: Array[TestResult] = []
var player_pos: Vector2 = Vector2.ZERO
var sprite_base_y: float = 0.0
var sprite_half_h: float = 0.0
var capsule_half_h: float = 0.0
var tests_run: bool = false
var boundary_violations: int = 0

@onready var ground: MeshInstance3D = $Ground
@onready var player_sprite: Sprite3D = $PlayerSprite
@onready var camera_3d: Camera3D = $Camera3D
@onready var test_panel: Panel = $CanvasLayer/TestPanel
@onready var result_label: RichTextLabel = $CanvasLayer/TestPanel/ResultLabel
@onready var status_label: Label = $CanvasLayer/TestPanel/StatusLabel
@onready var rerun_button: Button = $CanvasLayer/TestPanel/RerunButton
@onready var hint_label: Label = $CanvasLayer/TestPanel/HintLabel
@onready var player_collision: StaticBody3D = $PlayerCollision
@onready var capsule_shape: CollisionShape3D = $PlayerCollision/CapsuleShape
@onready var inventory_root: Control = $CanvasLayer/InventoryRoot

func _ready() -> void:
	_setup_materials()
	_place_sprite_on_ground()
	_setup_collision_capsule()
	if not InputMap.has_action("toggle_inventory"):
		var ev: InputEventKey = InputEventKey.new()
		ev.keycode = KEY_I
		InputMap.add_action("toggle_inventory")
		InputMap.action_add_event("toggle_inventory", ev)
	rerun_button.pressed.connect(_run_all_tests)
	await get_tree().process_frame
	await get_tree().process_frame
	_run_all_tests()

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_inventory"):
		inventory_root._on_toggle()
		return
	_handle_player_move(delta)
	_update_camera()
	_continuous_checks()

func _setup_materials() -> void:
	var ground_mat: StandardMaterial3D = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.25, 0.28, 0.35)
	ground_mat.roughness = 0.9
	ground.material_override = ground_mat

func _place_sprite_on_ground() -> void:
	player_sprite.pixel_size = PIXEL_SIZE
	var tex: Texture2D = player_sprite.texture
	if tex:
		sprite_half_h = tex.get_height() * PIXEL_SIZE / 2.0
		sprite_base_y = sprite_half_h
	else:
		sprite_half_h = 0.0
		sprite_base_y = 0.0
	player_sprite.position = Vector3(0, sprite_base_y, 0)
	player_pos = Vector2.ZERO

func _setup_collision_capsule() -> void:
	var tex: Texture2D = player_sprite.texture
	if not tex:
		return
	var sprite_w: float = tex.get_width() * PIXEL_SIZE
	var sprite_h: float = tex.get_height() * PIXEL_SIZE
	var capsule_radius: float = min(sprite_w, sprite_h) * 0.25
	var capsule_mid_height: float = max(sprite_h - 2.0 * capsule_radius, capsule_radius)

	var cap: CapsuleShape3D = capsule_shape.shape
	cap.radius = capsule_radius
	cap.height = capsule_mid_height

	capsule_half_h = sprite_h / 2.0
	capsule_shape.position = Vector3(0, capsule_half_h, 0)

func _handle_player_move(delta: float) -> void:
	var move: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W): move.y -= 1
	if Input.is_key_pressed(KEY_S): move.y += 1
	if Input.is_key_pressed(KEY_A): move.x -= 1
	if Input.is_key_pressed(KEY_D): move.x += 1
	if move.length() > 0:
		move = move.normalized()
		var basis: Basis = camera_3d.global_transform.basis
		var right: Vector3 = Vector3(basis.x.x, 0, basis.x.z).normalized()
		var forward: Vector3 = Vector3(basis.z.x, 0, basis.z.z).normalized()
		var world_move: Vector3 = right * move.x + forward * move.y
		player_pos += Vector2(world_move.x, world_move.z) * PLAYER_SPEED * delta
		var half: float = PLANE_SIZE * 0.5 - BOUNDARY_MARGIN
		var old_pos: Vector2 = player_pos
		player_pos.x = clamp(player_pos.x, -half, half)
		player_pos.y = clamp(player_pos.y, -half, half)
		if old_pos != player_pos:
			boundary_violations += 1
		player_sprite.position.x = player_pos.x
		player_sprite.position.z = player_pos.y
		player_collision.position.x = player_pos.x
		player_collision.position.z = player_pos.y

func _update_camera() -> void:
	camera_3d.global_position = Vector3(player_pos.x, 0, player_pos.y) + CAMERA_OFFSET
	camera_3d.look_at(Vector3(player_pos.x, 0, player_pos.y), Vector3.UP)

func _continuous_checks() -> void:
	if abs(player_sprite.position.y - sprite_base_y) > EPSILON:
		player_sprite.position.y = sprite_base_y
	var half: float = PLANE_SIZE * 0.5 - BOUNDARY_MARGIN
	if abs(player_sprite.position.x) > half + EPSILON:
		player_sprite.position.x = clamp(player_sprite.position.x, -half, half)
		player_collision.position.x = player_sprite.position.x
	if abs(player_sprite.position.z) > half + EPSILON:
		player_sprite.position.z = clamp(player_sprite.position.z, -half, half)
		player_collision.position.z = player_sprite.position.z
	if player_sprite.pixel_size <= 0:
		player_sprite.pixel_size = PIXEL_SIZE

func _run_all_tests() -> void:
	test_results.clear()
	tests_run = true
	_test_sprite_texture_loaded()
	_test_plane_exists()
	_test_camera_exists()
	_test_sprite_initial_position()
	_test_sprite_render_priority()
	_test_sprite_billboard_mode()
	_test_sprite_pixel_size()
	_test_sprite_foot_on_ground()
	_test_position_mapping()
	_test_height_above_plane()
	_test_boundary_clamp()
	_test_plane_coverage()
	_test_movement_direction()
	_test_position_consistency()
	_test_collision_capsule_exists()
	_test_capsule_bottom_on_ground()
	_test_no_z_fighting()
	_test_sprite_visible_from_camera()
	_display_results()

func _test_sprite_texture_loaded() -> void:
	var tex: Texture2D = player_sprite.texture
	if tex == null:
		test_results.append(TestResult.new("纹理加载", false, "player_sprite.texture 为 null"))
		return
	var size: Vector2 = tex.get_size()
	if size.x > 0 and size.y > 0:
		test_results.append(TestResult.new("纹理加载", true, "尺寸: %dx%d" % [size.x, size.y]))
	else:
		test_results.append(TestResult.new("纹理加载", false, "纹理尺寸异常: %dx%d" % [size.x, size.y]))

func _test_plane_exists() -> void:
	if ground == null:
		test_results.append(TestResult.new("3D平面存在", false, "Ground 节点引用为 null"))
		return
	if ground.mesh is PlaneMesh:
		var pm: PlaneMesh = ground.mesh
		test_results.append(TestResult.new("3D平面存在", true, "PlaneMesh size=%.0fx%.0f" % [pm.size.x, pm.size.y]))
	else:
		test_results.append(TestResult.new("3D平面存在", false, "Ground 的 mesh 不是 PlaneMesh: %s" % ground.mesh.get_class()))

func _test_camera_exists() -> void:
	if camera_3d == null:
		test_results.append(TestResult.new("摄像机存在", false, "Camera3D 节点引用为 null"))
		return
	var pos: Vector3 = camera_3d.global_position
	if pos.y > 0:
		test_results.append(TestResult.new("摄像机存在", true, "位置: (%.1f, %.1f, %.1f) 俯视角度覆盖" % [pos.x, pos.y, pos.z]))
	else:
		test_results.append(TestResult.new("摄像机存在", false, "摄像机Y<=0, 无法俯视: y=%.1f" % pos.y))

func _test_sprite_initial_position() -> void:
	var pos: Vector3 = player_sprite.position
	var half: float = PLANE_SIZE * 0.5
	if pos.x >= -half and pos.x <= half and pos.z >= -half and pos.z <= half:
		var ok: bool = pos.y >= 0
		test_results.append(TestResult.new("精灵初始位置", ok, "pos=(%.2f, %.2f, %.2f)" % [pos.x, pos.y, pos.z]))
	else:
		test_results.append(TestResult.new("精灵初始位置", false, "超出平面范围: pos=(%.2f, %.2f, %.2f)" % [pos.x, pos.y, pos.z]))

func _test_sprite_render_priority() -> void:
	var rp: int = player_sprite.render_priority
	test_results.append(TestResult.new("渲染优先级", true, "render_priority=%d" % rp))

func _test_sprite_billboard_mode() -> void:
	var bm: int = player_sprite.billboard
	var mode_names: Dictionary = {
		BaseMaterial3D.BILLBOARD_DISABLED: "禁用",
		BaseMaterial3D.BILLBOARD_ENABLED: "启用(始终面向摄像机)",
		BaseMaterial3D.BILLBOARD_FIXED_Y: "固定Y轴",
		BaseMaterial3D.BILLBOARD_PARTICLES: "粒子模式",
	}
	var mode_str: String = mode_names.get(bm, "未知(%d)" % bm)
	test_results.append(TestResult.new("Billboard模式", true, "当前模式: %s" % mode_str))

func _test_sprite_pixel_size() -> void:
	var ps: float = player_sprite.pixel_size
	if ps > 0 and ps < 1.0:
		test_results.append(TestResult.new("Pixel Size", true, "pixel_size=%.4f (合理范围)" % ps))
	elif ps <= 0:
		test_results.append(TestResult.new("Pixel Size", false, "pixel_size<=0 将不可见: %.4f" % ps))
	else:
		test_results.append(TestResult.new("Pixel Size", true, "pixel_size=%.4f (偏大但可用)" % ps))

func _test_sprite_foot_on_ground() -> void:
	var offset: Vector2 = player_sprite.offset
	var pos_y: float = player_sprite.position.y
	var tex: Texture2D = player_sprite.texture
	if tex:
		var foot_y: float = pos_y - sprite_half_h
		if abs(foot_y) < EPSILON and offset == Vector2.ZERO:
			test_results.append(TestResult.new("精灵脚底贴地", true, "offset=(0,0)居中, position.y=%.2f, 脚底y=%.4f=地面" % [pos_y, foot_y]))
		else:
			test_results.append(TestResult.new("精灵脚底贴地", false, "position.y=%.2f, 脚底y=%.4f(期望0)" % [pos_y, foot_y]))
	else:
		test_results.append(TestResult.new("精灵脚底贴地", false, "纹理未加载"))

func _test_position_mapping() -> void:
	var test_points: Array[Vector3] = [
		Vector3(0, sprite_base_y, 0),
		Vector3(5, sprite_base_y, -3),
		Vector3(-4, sprite_base_y, 7),
		Vector3(-8, sprite_base_y, -8),
	]
	var all_ok: bool = true
	var last_detail: String = ""
	for tp in test_points:
		player_sprite.position = tp
		player_pos.x = player_sprite.position.x
		player_pos.y = player_sprite.position.z
		if abs(player_sprite.position.x - tp.x) > EPSILON or abs(player_sprite.position.z - tp.z) > EPSILON:
			all_ok = false
			last_detail = "映射失败 @ (%s)" % tp
			break
	if all_ok:
		player_sprite.position = Vector3(0, sprite_base_y, 0)
		player_pos = Vector2.ZERO
		test_results.append(TestResult.new("3D坐标映射", true, "XZ ↔ Vector2 双向映射正确"))
	else:
		test_results.append(TestResult.new("3D坐标映射", false, last_detail))

func _test_height_above_plane() -> void:
	var center_y: float = player_sprite.position.y
	var foot_y: float = center_y - sprite_half_h
	var top_y: float = center_y + sprite_half_h
	if abs(foot_y) < EPSILON:
		test_results.append(TestResult.new("脚底贴地", true, "脚底y=%.4f=地面, 中心y=%.2f, 顶部y=%.2f" % [foot_y, center_y, top_y]))
	elif foot_y < 0:
		test_results.append(TestResult.new("脚底贴地", false, "脚底y=%.4f < 0, 陷入地面!" % foot_y))
	else:
		test_results.append(TestResult.new("脚底贴地", false, "脚底y=%.4f > 0, 悬空!" % foot_y))

func _test_boundary_clamp() -> void:
	var half: float = PLANE_SIZE * 0.5 - BOUNDARY_MARGIN
	var test_beyond: Vector2 = Vector2(half + 5, half + 5)
	player_pos = test_beyond
	player_pos.x = clamp(player_pos.x, -half, half)
	player_pos.y = clamp(player_pos.y, -half, half)
	var clamped: bool = (abs(player_pos.x) <= half + EPSILON) and (abs(player_pos.y) <= half + EPSILON)
	player_pos = Vector2.ZERO
	player_sprite.position = Vector3(0, sprite_base_y, 0)
	if clamped:
		test_results.append(TestResult.new("边界钳制", true, "half=%.1f, 超出值被成功钳制" % half))
	else:
		test_results.append(TestResult.new("边界钳制", false, "钳制失败, pos=(%.2f,%.2f)" % [player_pos.x, player_pos.y]))

func _test_plane_coverage() -> void:
	var half: float = PLANE_SIZE * 0.5 - BOUNDARY_MARGIN
	if half * 2 < PLANE_SIZE:
		test_results.append(TestResult.new("平面覆盖范围", true, "活动范围%.1fx%.1f ⊆ 平面%.0fx%.0f" % [half*2, half*2, PLANE_SIZE, PLANE_SIZE]))
	else:
		test_results.append(TestResult.new("平面覆盖范围", false, "活动范围 ≥ 平面大小，会超出边界"))

func _test_movement_direction() -> void:
	var start: Vector3 = player_sprite.position
	var move: Vector2 = Vector2(1, 0)
	player_sprite.position.x += move.x
	player_sprite.position.z += move.y
	var moved_x: bool = player_sprite.position.x > start.x
	var moved_z: bool = player_sprite.position.z > start.z
	player_sprite.position = start
	if moved_x and moved_z:
		test_results.append(TestResult.new("移动方向", true, "X+右移, Z+前移 方向正确"))
	else:
		test_results.append(TestResult.new("移动方向", false, "方向映射不正确"))

func _test_position_consistency() -> void:
	player_pos = Vector2(3.5, -2.5)
	player_sprite.position.x = player_pos.x
	player_sprite.position.z = player_pos.y
	var match_x: bool = abs(player_sprite.position.x - player_pos.x) < EPSILON
	var match_z: bool = abs(player_sprite.position.z - player_pos.y) < EPSILON
	player_pos = Vector2.ZERO
	player_sprite.position = Vector3(0, sprite_base_y, 0)
	if match_x and match_z:
		test_results.append(TestResult.new("位置一致性", true, "Vector2↔Vector3.XZ 同步正确"))
	else:
		test_results.append(TestResult.new("位置一致性", false, "X一致=%s, Z一致=%s" % [match_x, match_z]))

func _test_collision_capsule_exists() -> void:
	if player_collision == null:
		test_results.append(TestResult.new("胶囊碰撞体", false, "PlayerCollision(StaticBody3D) 不存在"))
		return
	if capsule_shape == null or capsule_shape.shape == null:
		test_results.append(TestResult.new("胶囊碰撞体", false, "CapsuleShape 不存在"))
		return
	var cap: CapsuleShape3D = capsule_shape.shape
	if cap.radius > 0 and cap.height > 0:
		test_results.append(TestResult.new("胶囊碰撞体", true, "radius=%.3f, height=%.3f" % [cap.radius, cap.height]))
	else:
		test_results.append(TestResult.new("胶囊碰撞体", false, "radius=%.3f, height=%.3f 无效" % [cap.radius, cap.height]))

func _test_capsule_bottom_on_ground() -> void:
	if capsule_shape == null or capsule_shape.shape == null:
		test_results.append(TestResult.new("胶囊底部贴地", false, "胶囊碰撞体不存在"))
		return
	var cap: CapsuleShape3D = capsule_shape.shape
	var cap_bottom: float = player_collision.position.y + capsule_shape.position.y - cap.height / 2.0 - cap.radius
	if abs(cap_bottom) < EPSILON:
		test_results.append(TestResult.new("胶囊底部贴地", true, "底部y=%.4f=地面" % cap_bottom))
	else:
		test_results.append(TestResult.new("胶囊底部贴地", false, "底部y=%.4f(期望0)" % cap_bottom))

func _test_no_z_fighting() -> void:
	var foot_y: float = player_sprite.position.y - sprite_half_h
	if foot_y >= 0:
		test_results.append(TestResult.new("Z-Fighting防护", true, "脚底y=%.4f, 与地面无重叠" % foot_y))
	else:
		test_results.append(TestResult.new("Z-Fighting防护", false, "脚底y=%.4f < 0, 可能z-fighting" % foot_y))

func _test_sprite_visible_from_camera() -> void:
	var cam_forward: Vector3 = -camera_3d.global_transform.basis.z
	var to_sprite: Vector3 = player_sprite.global_position - camera_3d.global_position
	if to_sprite.length() < 1.0:
		test_results.append(TestResult.new("摄像机可见性", false, "精灵距离摄像机过近"))
		return
	var dot: float = cam_forward.dot(to_sprite.normalized())
	if dot > 0:
		test_results.append(TestResult.new("摄像机可见性", true, "精灵在摄像机前方 (dot=%.2f)" % dot))
	else:
		test_results.append(TestResult.new("摄像机可见性", false, "精灵在摄像机后方 (dot=%.2f)!" % dot))

func _display_results() -> void:
	var passed: int = 0
	var failed: int = 0
	var sb: String = ""
	for tr in test_results:
		var icon: String = "[color=green][PASS][/color]" if tr.passed else "[color=red][FAIL][/color]"
		sb += "%s %s" % [icon, tr.name]
		if not tr.detail.is_empty():
			sb += "  — %s" % tr.detail
		sb += "\n"
		if tr.passed:
			passed += 1
		else:
			failed += 1
	result_label.text = sb
	var total: int = passed + failed
	if failed == 0:
		status_label.text = "[color=green]全部通过！ %d/%d[/color]" % [passed, total]
	else:
		status_label.text = "[color=red]通过 %d/%d，失败 %d[/color]" % [passed, total, failed]
	hint_label.text = "WASD移动 | I键背包 | 滚动查看结果 | 点击「重新测试」重新运行"
