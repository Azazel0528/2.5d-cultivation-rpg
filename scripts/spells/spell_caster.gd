extends CharacterBody2D

## 元素施法白盒 —— 1-5 输入元素, Q 施法
## 单元素(5) + 双元素(15) + 三元素(15: AAA×5 + ABC×10)

const MAX_ELEMENTS = 3
const SPEED = 400.0

var element_buffer: Array[int] = []
var mouse_target: Vector2 = Vector2.ZERO

var can_cast := true
const CAST_COOLDOWN := 0.5

# 左键法器攻击
var can_shoot := true
const SHOOT_COOLDOWN := 0.25
const SHOOT_DAMAGE := 8.0

# 控制模式
var control_mode: String = "classic"  # "classic" | "modern"

# 面向方向（现代模式）
var facing_dir: Vector2 = Vector2.RIGHT

# 现代模式：点选移动 + 键盘状态
var has_move_target: bool = false
var move_target: Vector2 = Vector2.ZERO
var _modern_prev_keys: Dictionary = {}

@onready var element_labels: Array = []
@onready var cooldown_bar: ColorRect = $HUD/CooldownBar
@onready var hud: CanvasLayer = $HUD
var spell_name_hud: Label = null
var mode_label: Label = null


func _ready() -> void:
	for i in range(MAX_ELEMENTS):
		var label = hud.get_node("Slot" + str(i + 1))
		element_labels.append(label)
	cooldown_bar.visible = false
	# 持久显示最近施法名称的 HUD 标签
	spell_name_hud = Label.new()
	spell_name_hud.position = Vector2(20, 70)
	spell_name_hud.add_theme_font_size_override("font_size", 16)
	spell_name_hud.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	hud.add_child(spell_name_hud)
	# 模式切换提示
	mode_label = Label.new()
	mode_label.position = Vector2(20, 50)
	mode_label.add_theme_font_size_override("font_size", 14)
	mode_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8, 0.7))
	mode_label.text = "[Tab] 切换模式 — 经典"
	hud.add_child(mode_label)


func _physics_process(_delta: float) -> void:
	var dir: Vector2
	if control_mode == "classic":
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	else:
		# 现代模式：右键点击移动
		dir = Vector2.ZERO
		if Input.is_action_just_pressed("lock_target"):
			move_target = get_global_mouse_position()
			has_move_target = true
		if has_move_target:
			var diff = move_target - position
			if diff.length_squared() > 100:
				dir = diff.normalized()
			else:
				has_move_target = false
	velocity = dir * SPEED
	move_and_slide()
	mouse_target = get_global_mouse_position()

	# 跟踪面向方向
	if dir.length_squared() > 0.01:
		facing_dir = dir.normalized()

	# 模式切换
	if Input.is_action_just_pressed("mode_switch"):
		_toggle_mode()

	if control_mode == "classic":
		_classic_input()
	else:
		_modern_input()


func _classic_input() -> void:
	for i in range(1, 6):
		if Input.is_action_just_pressed("element_" + str(i)):
			add_element(i)

	if Input.is_action_just_pressed("cast_q"):
		cast_spell()

	if Input.is_action_just_pressed("cast_spell"):
		_shoot_projectile()


func _modern_input() -> void:
	# Q/W/E/R/T = 元素 1-5
	var key_map = {KEY_Q: 1, KEY_W: 2, KEY_E: 3, KEY_R: 4, KEY_T: 5}
	for keycode in key_map:
		var now = Input.is_key_pressed(keycode)
		if now and not _modern_prev_keys.get(keycode, false):
			add_element(key_map[keycode])
		_modern_prev_keys[keycode] = now

	# 左键 = 普通攻击
	if Input.is_action_just_pressed("cast_spell"):
		_shoot_projectile()

	# 空格 = 施法
	if Input.is_action_just_pressed("dodge"):
		cast_spell()


func _toggle_mode() -> void:
	if control_mode == "classic":
		control_mode = "modern"
		mode_label.text = "[Tab] 切换模式 — 现代"
	else:
		control_mode = "classic"
		mode_label.text = "[Tab] 切换模式 — 经典"


func add_element(e: int) -> void:
	if element_buffer.size() >= MAX_ELEMENTS:
		element_buffer.pop_front()
	element_buffer.append(e)
	_update_hud()


func cast_spell() -> void:
	if element_buffer.is_empty() or not can_cast:
		return

	var combo = element_buffer.duplicate()
	element_buffer.clear()
	_update_hud()

	can_cast = false
	cooldown_bar.visible = true
	var tw := create_tween()
	tw.tween_property(cooldown_bar, "scale:x", 0.0, CAST_COOLDOWN).from(1.0)
	tw.tween_callback(func():
		can_cast = true
		cooldown_bar.visible = false
		cooldown_bar.scale.x = 1.0
	)

	if combo.size() == 1:
		_cast_single(combo[0])
	elif combo.size() == 2:
		combo.sort()
		_cast_double(combo[0], combo[1])
	else:
		combo.sort()
		_cast_triple(combo[0], combo[1], combo[2])
	_show_spell_label(_get_spell_name(combo), _get_element_string(combo))


# ==================== 单元素法术 ====================

func _cast_single(e: int) -> void:
	match e:
		1: _spell_jin()
		2: _spell_mu()
		3: _spell_shui()
		4: _spell_huo()
		5: _spell_tu()


func _spell_jin() -> void:
	## 风刃术 — 凸面朝前的月牙风刃 + 粒子拖尾 + 命中爆发
	var dir = (mouse_target - position).normalized()
	var angle = dir.angle()
	var end_pos = position + dir * 500
	var side = Vector2(dir.y, -dir.x)

	# main crescent blade — convex face forward
	var blade_count = 14
	var blades: Array[ColorRect] = []
	for i in range(blade_count):
		var t = float(i) / (blade_count - 1)
		var blade_width = (t - 0.5) * 34
		var forward_curve = sin(t * PI) * 24
		var thick = 4 + sin(t * PI) * 8
		var part = _make_rect(
			Color(0.5 + 0.25 * sin(t * PI), 0.75, 1.0, 0.85 - t * 0.3),
			Vector2(6, thick)
		)
		part.position = position + dir * forward_curve + side * blade_width
		part.rotation = angle
		get_parent().add_child(part)
		blades.append(part)

	# glow layers
	var glow = _make_rect(Color(0.5, 0.75, 1.0, 0.18), Vector2(72, 22))
	glow.position = position
	glow.rotation = angle
	get_parent().add_child(glow)

	var glow2 = _make_rect(Color(0.4, 0.7, 1.0, 0.10), Vector2(90, 32))
	glow2.position = position
	glow2.rotation = angle
	get_parent().add_child(glow2)

	# trail particles
	for _i in range(18):
		var p = _make_rect(
			Color(0.55, 0.8, 1.0, randf_range(0.3, 0.65)),
			Vector2(randf_range(2, 5), randf_range(2, 5))
		)
		p.position = position - dir * randf_range(5, 55) + side * randf_range(-12, 12)
		get_parent().add_child(p)
		var pt := create_tween().set_parallel(true)
		pt.tween_property(p, "position", p.position + dir * randf_range(250, 550), randf_range(0.12, 0.25))
		pt.tween_property(p, "modulate:a", 0.0, randf_range(0.15, 0.3))
		pt.tween_callback(p.queue_free)

	# fly all parts
	for blade in blades:
		var bt := create_tween()
		bt.tween_property(blade, "position", blade.position + dir * 530, 0.16)
		bt.tween_callback(blade.queue_free)

	for g in [glow, glow2]:
		var gt := create_tween()
		gt.tween_property(g, "position", g.position + dir * 530, 0.19)
		gt.tween_callback(g.queue_free)

	# impact burst
	var impact_tw := create_tween()
	impact_tw.tween_interval(0.16)
	impact_tw.tween_callback(func():
		for _i in range(12):
			var spark = _make_rect(Color(0.55, 0.82, 1.0, 0.85), Vector2(3, 3))
			spark.position = end_pos
			get_parent().add_child(spark)
			var sd = Vector2.RIGHT.rotated(randf_range(0, TAU))
			var st := create_tween().set_parallel(true)
			st.tween_property(spark, "position", end_pos + sd * randf_range(25, 70), randf_range(0.12, 0.25))
			st.tween_property(spark, "modulate:a", 0.0, 0.22)
			st.tween_callback(spark.queue_free)
		var ring = _make_rect(Color(0.5, 0.78, 1.0, 0.35), Vector2(4, 4))
		ring.position = end_pos
		get_parent().add_child(ring)
		var rt := create_tween().set_parallel(true)
		rt.tween_property(ring, "scale", Vector2(25, 25), 0.25)
		rt.tween_property(ring, "modulate:a", 0.0, 0.25)
		rt.tween_callback(ring.queue_free)
	)

	_hit_line(position, end_pos, 15, 30)


func _spell_mu() -> void:
	var zone = _make_rect(Color(0.2, 0.8, 0.3, 0.4), Vector2(100, 100))
	zone.position = mouse_target
	get_parent().add_child(zone)
	_pulse(zone, 0.8, 1.2, 0.3)
	_repeat_damage(zone, 1.0, 8, 30, 3.0)


func _spell_shui() -> void:
	var beam = _make_rect(Color(0.2, 0.4, 0.9, 0.7), Vector2(24, 300))
	beam.position = position
	beam.rotation = (mouse_target - position).angle()
	get_parent().add_child(beam)
	var end = position + (mouse_target - position).normalized() * 300
	var t := create_tween()
	t.tween_property(beam, "position", end, 0.15)
	t.tween_callback(beam.queue_free)
	_hit_line(position, end, 12, 40)


func _spell_huo() -> void:
	var ball = _make_rect(Color(1.0, 0.4, 0.1), Vector2(18, 18))
	ball.position = position
	get_parent().add_child(ball)
	var dir = (mouse_target - position).normalized()
	var t := create_tween()
	t.tween_property(ball, "position", position + dir * 350, 0.5)
	t.tween_callback(func():
		_explosion(ball.position, 60, 20, Color(1.0, 0.5, 0.1))
		ball.queue_free()
	)


func _spell_tu() -> void:
	var spikes = _make_rect(Color(0.6, 0.35, 0.15), Vector2(80, 80))
	spikes.position = mouse_target
	get_parent().add_child(spikes)
	spikes.scale = Vector2(0.3, 0.0)
	var t := create_tween().set_parallel(true)
	t.tween_property(spikes, "scale", Vector2(1.0, 1.0), 0.15).set_ease(Tween.EASE_OUT)
	t.tween_property(spikes, "modulate:a", 0.8, 0.5).from(1.0)
	t.chain().tween_callback(func():
		_damage_in_circle(spikes.global_position, 40, 18)
		spikes.queue_free()
	)


# ==================== 双元素法术 ====================

func _cast_double(a: int, b: int) -> void:
	match [a, b]:
		[1, 1]: _spell_aa_jin()
		[2, 2]: _spell_aa_mu()
		[3, 3]: _spell_aa_shui()
		[4, 4]: _spell_aa_huo()
		[5, 5]: _spell_aa_tu()
		[1, 2]: _spell_ab_jin_mu()
		[1, 3]: _spell_ab_jin_shui()
		[1, 4]: _spell_ab_jin_huo()
		[1, 5]: _spell_ab_jin_tu()
		[2, 3]: _spell_ab_mu_shui()
		[2, 4]: _spell_ab_mu_huo()
		[2, 5]: _spell_ab_mu_tu()
		[3, 4]: _spell_ab_shui_huo()
		[3, 5]: _spell_ab_shui_tu()
		[4, 5]: _spell_ab_huo_tu()
		_: _cast_single(a)


# AA 双同叠加

func _spell_aa_jin() -> void:
	## 双风刃 — 两道月牙风刃螺旋公转 + 龙卷拖尾
	var dir = (mouse_target - position).normalized()
	var angle = dir.angle()
	var end_pos = position + dir * 450
	var side = Vector2(dir.y, -dir.x)

	for i in [-1, 1]:
		var blade_center_offset = side * i * 25
		var blade_parts: Array[ColorRect] = []
		var part_offsets: Array[Vector2] = []
		for j in range(10):
			var t = float(j) / 9
			var blade_width = (t - 0.5) * 26
			var forward_curve = sin(t * PI) * 16
			var thick = 2 + sin(t * PI) * 5
			var part = _make_rect(
				Color(0.5 + 0.3 * sin(t * PI), 0.75, 1.0, 0.82 - t * 0.3),
				Vector2(4, thick)
			)
			var local_off = dir * forward_curve + side * blade_width * i
			part.position = position + blade_center_offset + local_off
			part.rotation = angle
			get_parent().add_child(part)
			blade_parts.append(part)
			part_offsets.append(local_off)

		for idx in range(blade_parts.size()):
			var part = blade_parts[idx]
			var local_offset = part_offsets[idx]
			var bt := create_tween()
			bt.tween_method(func(progress):
				var orbit_angle = progress * i * TAU * 2
				var rotated = local_offset.rotated(orbit_angle)
				part.position = position + blade_center_offset + dir * progress * 480 + rotated
			, 0.0, 1.0, 0.4).set_trans(Tween.TRANS_LINEAR)
			bt.tween_callback(part.queue_free)
		_hit_line(blade_parts[0].position, blade_parts[0].position + dir * 480, 13, 40)

	# helix trail particles
	for _i in range(25):
		var p = _make_rect(
			Color(0.5 + randf() * 0.2, 0.75, 1.0, randf_range(0.2, 0.5)),
			Vector2(randf_range(2, 4), randf_range(2, 4))
		)
		p.position = position - dir * randf_range(0, 40) + side * randf_range(-20, 20)
		get_parent().add_child(p)
		var pt := create_tween().set_parallel(true)
		pt.tween_property(p, "position", p.position + dir * randf_range(250, 500), randf_range(0.15, 0.35))
		pt.tween_property(p, "modulate:a", 0.0, randf_range(0.2, 0.4))
		pt.tween_callback(p.queue_free)

	# impact burst at end
	var impact_tw := create_tween()
	impact_tw.tween_interval(0.4)
	impact_tw.tween_callback(func():
		for _i in range(16):
			var spark = _make_rect(Color(0.55, 0.82, 1.0, 0.85), Vector2(3, 3))
			spark.position = end_pos
			get_parent().add_child(spark)
			var sd = Vector2.RIGHT.rotated(randf_range(0, TAU))
			var st := create_tween().set_parallel(true)
			st.tween_property(spark, "position", end_pos + sd * randf_range(30, 80), randf_range(0.12, 0.25))
			st.tween_property(spark, "modulate:a", 0.0, 0.22)
			st.tween_callback(spark.queue_free)
		var ring = _make_rect(Color(0.5, 0.78, 1.0, 0.35), Vector2(4, 4))
		ring.position = end_pos
		get_parent().add_child(ring)
		var rt := create_tween().set_parallel(true)
		rt.tween_property(ring, "scale", Vector2(30, 30), 0.3)
		rt.tween_property(ring, "modulate:a", 0.0, 0.3)
		rt.tween_callback(ring.queue_free)
	)

func _spell_aa_mu() -> void:
	var zone = _make_rect(Color(0.2, 0.8, 0.3, 0.4), Vector2(160, 160))
	zone.position = mouse_target
	get_parent().add_child(zone)
	_pulse(zone, 0.7, 1.3, 0.25)
	_repeat_damage(zone, 0.6, 12, 30, 3.5)


func _spell_aa_shui() -> void:
	var beam = _make_rect(Color(0.2, 0.4, 0.9, 0.7), Vector2(48, 350))
	beam.position = position
	beam.rotation = (mouse_target - position).angle()
	get_parent().add_child(beam)
	var end = position + (mouse_target - position).normalized() * 350
	var t := create_tween()
	t.tween_property(beam, "position", end, 0.18)
	t.tween_callback(beam.queue_free)
	_hit_line(position, end, 15, 40)


func _spell_aa_huo() -> void:
	var ball = _make_rect(Color(1.0, 0.3, 0.05), Vector2(26, 26))
	ball.position = position
	get_parent().add_child(ball)
	var dir = (mouse_target - position).normalized()
	var t := create_tween()
	t.tween_property(ball, "position", position + dir * 350, 0.5)
	t.tween_callback(func():
		_explosion(ball.position, 90, 30, Color(1.0, 0.4, 0.05))
		ball.queue_free()
	)


func _spell_aa_tu() -> void:
	var spikes = _make_rect(Color(0.6, 0.35, 0.15), Vector2(130, 130))
	spikes.position = mouse_target
	get_parent().add_child(spikes)
	spikes.scale = Vector2(0.2, 0.0)
	var t := create_tween().set_parallel(true)
	t.tween_property(spikes, "scale", Vector2(1.0, 1.0), 0.2).set_ease(Tween.EASE_OUT)
	t.tween_property(spikes, "modulate:a", 0.8, 0.6).from(1.0)
	t.chain().tween_callback(func():
		_damage_in_circle(spikes.global_position, 65, 25)
		spikes.queue_free()
	)


# AB 双异混合

func _spell_ab_jin_huo() -> void:
	## 火舞旋风 — 火龙卷向前推进，灼烧路径
	var tornado = _make_rect(Color(1.0, 0.4, 0.0, 0.7), Vector2(40, 60))
	tornado.position = position
	tornado.rotation = (mouse_target - position).angle()
	get_parent().add_child(tornado)
	var rot_tw := create_tween().set_loops()
	rot_tw.tween_property(tornado, "rotation", tornado.rotation + PI * 2, 0.4)
	var dir = (mouse_target - position).normalized()
	var end = position + dir * 300
	var t := create_tween()
	t.tween_property(tornado, "position", end, 0.6)
	t.tween_callback(tornado.queue_free)
	_hit_line(position, end, 18, 50)

func _spell_ab_huo_tu() -> void:
	for i in range(5):
		var angle = (mouse_target - position).angle() + (i - 2) * 0.2
		var p = _make_rect(Color(1.0, 0.4, 0.1), Vector2(10, 10))
		p.position = position
		get_parent().add_child(p)
		var t := create_tween()
		t.tween_property(p, "position", position + Vector2.RIGHT.rotated(angle) * 250, 0.4)
		t.tween_callback(p.queue_free)
		if i == 2:
			_hit_line(position, position + Vector2.RIGHT.rotated(angle) * 250, 15, 40)


func _spell_ab_shui_huo() -> void:
	var steam = _make_rect(Color(0.8, 0.8, 0.9, 0.5), Vector2(120, 120))
	steam.position = mouse_target
	get_parent().add_child(steam)
	var t := create_tween().set_parallel(true)
	t.tween_property(steam, "scale", Vector2(1.5, 1.5), 0.5).from(Vector2(0.2, 0.2))
	t.tween_property(steam, "modulate:a", 0.0, 0.5)
	t.chain().tween_callback(steam.queue_free)
	_damage_in_circle(steam.global_position, 60, 16)


func _spell_ab_mu_shui() -> void:
	var heal = _make_rect(Color(0.1, 0.9, 0.4, 0.3), Vector2(80, 80))
	heal.position = mouse_target
	get_parent().add_child(heal)
	_pulse(heal, 0.9, 1.1, 0.5)
	_cleanup_after(heal, 2.0)


func _spell_ab_jin_tu() -> void:
	## 沙尘暴 — 大范围沙尘AOE，低伤害+减速
	var storm = _make_rect(Color(0.7, 0.6, 0.3, 0.35), Vector2(160, 160))
	storm.position = mouse_target
	get_parent().add_child(storm)
	for _i in range(12):
		var grain = _make_rect(Color(0.75, 0.65, 0.35, 0.6), Vector2(4, 4))
		grain.position = storm.position + Vector2(randf_range(-60, 60), randf_range(-60, 60))
		get_parent().add_child(grain)
		var gt := create_tween().set_loops()
		gt.tween_property(grain, "position", grain.position + Vector2(randf_range(-30, 30), randf_range(-30, 30)), 0.5 + randf() * 0.5)
		gt.tween_property(grain, "position", grain.position, 0.5 + randf() * 0.5)
		_cleanup_after(grain, 3.0)
	_pulse(storm, 0.9, 1.1, 0.4)
	_repeat_damage(storm, 0.6, 5, 80, 3.0)

func _spell_ab_mu_huo() -> void:
	var seed = _make_rect(Color(0.3, 0.8, 0.1), Vector2(14, 14))
	seed.position = mouse_target
	get_parent().add_child(seed)
	var t := create_tween()
	t.tween_property(seed, "scale", Vector2(0.5, 0.5), 0.8)
	t.tween_callback(func():
		_explosion(seed.position, 70, 25, Color(1.0, 0.5, 0.0))
		seed.queue_free()
	)


func _spell_ab_jin_shui() -> void:
	## 岚 — 锥形冰风暴，击退+减速
	var dir = (mouse_target - position).normalized()
	for i in range(7):
		var gust = _make_rect(Color(0.5, 0.75, 1.0, 0.6), Vector2(12, 50 + i * 20))
		var angle = dir.angle() + (i - 3) * 0.12
		gust.position = position + Vector2.RIGHT.rotated(angle) * (30 + i * 15)
		gust.rotation = angle
		get_parent().add_child(gust)
		var t := create_tween()
		t.tween_property(gust, "position", gust.position + Vector2.RIGHT.rotated(angle) * 200, 0.35)
		t.tween_property(gust, "modulate:a", 0.0, 0.3).set_delay(0.1)
		t.tween_callback(gust.queue_free)
	_hit_line(position, position + dir * 250, 16, 80)

func _spell_ab_mu_tu() -> void:
	var thorns = _make_rect(Color(0.3, 0.5, 0.1, 0.4), Vector2(100, 100))
	thorns.position = mouse_target
	get_parent().add_child(thorns)
	_repeat_damage(thorns, 0.8, 6, 30, 3.0)


func _spell_ab_jin_mu() -> void:
	## 叶刃 — 发射多枚旋转叶刃，穿透路径上的敌人
	var dir = (mouse_target - position).normalized()
	for i in range(5):
		var leaf = _make_rect(Color(0.3, 0.8, 0.2, 0.8), Vector2(6, 18))
		leaf.position = position + Vector2(i - 2, i - 2) * 10
		leaf.rotation = dir.angle() + (i - 2) * 0.2
		get_parent().add_child(leaf)
		var rot := create_tween().set_loops()
		rot.tween_property(leaf, "rotation", leaf.rotation + PI * 2, 0.3)
		var t := create_tween()
		t.tween_property(leaf, "position", leaf.position + dir * 400, 0.35)
		t.tween_callback(leaf.queue_free)
		_hit_line(leaf.position, leaf.position + dir * 400, 8, 30)

func _spell_ab_shui_tu() -> void:
	var qs = _make_rect(Color(0.5, 0.4, 0.2, 0.5), Vector2(90, 90))
	qs.position = mouse_target
	get_parent().add_child(qs)
	_repeat_damage(qs, 0.5, 5, 30, 2.5)


# ==================== 三元素法术 ====================

func _cast_triple(a: int, b: int, c: int) -> void:
	var key = "%d%d%d" % [a, b, c]

	# --- AAA 三同叠加 (5 个) ---
	match key:
		"111": _spell_aaa_jin()
		"222": _spell_aaa_mu()
		"333": _spell_aaa_shui()
		"444": _spell_aaa_huo()
		"555": _spell_aaa_tu()
		# --- ABC 三异混合 (10 个) ---
		"123": _spell_abc_jin_mu_shui()
		"124": _spell_abc_jin_mu_huo()
		"125": _spell_abc_jin_mu_tu()
		"134": _spell_abc_jin_shui_huo()
		"135": _spell_abc_jin_shui_tu()
		"145": _spell_abc_jin_huo_tu()
		"234": _spell_abc_mu_shui_huo()
		"235": _spell_abc_mu_shui_tu()
		"245": _spell_abc_mu_huo_tu()
		"345": _spell_abc_shui_huo_tu()
		_: _cast_double(a, b)  # AAB/ABA/etc fallback 到双元素


# ===== AAA: 三同叠加 =====

func _spell_aaa_jin() -> void:
	## 赛琳娅的断罪飞翔 — 拔刀斩：突进 + 弧形刀光 + 收刀爆发
	var dash_dir = (mouse_target - position).normalized()
	var dash_dist = 300.0
	var side = Vector2(dash_dir.y, -dash_dir.x)
	var start_pos = position
	var end_pos = start_pos + dash_dir * dash_dist

	# charge wind
	_flash_player(Color(0.6, 0.85, 1.0), 0.5)
	for _i in range(20):
		var p = _make_rect(
			Color(0.5, 0.75, 1.0, randf_range(0.5, 0.9)),
			Vector2(randf_range(2, 5), randf_range(2, 5))
		)
		p.position = end_pos + side * randf_range(-25, 25) - dash_dir * randf_range(0, 15)
		get_parent().add_child(p)
		var ct := create_tween().set_parallel(true)
		ct.tween_property(p, "position", p.position - dash_dir * randf_range(20, 80), randf_range(0.1, 0.25))
		ct.tween_property(p, "modulate:a", 0.0, randf_range(0.15, 0.3))
		ct.tween_callback(p.queue_free)

	# after-images during dash
	for i in range(5):
		var ghost = _make_rect(Color(0.5, 0.75, 1.0, 0.35 - i * 0.06), Vector2(32, 32))
		ghost.position = start_pos
		get_parent().add_child(ghost)
		var gt := create_tween()
		gt.tween_property(ghost, "position", end_pos, 0.25).set_delay(i * 0.03)
		gt.tween_property(ghost, "modulate:a", 0.0, 0.3).set_delay(i * 0.03 + 0.1)
		gt.tween_callback(ghost.queue_free)

	# player dash
	var tw := create_tween()
	tw.tween_property(self, "position", end_pos, 0.2).set_ease(Tween.EASE_OUT)

	# single large arc slash — 拔刀斩
	var arc_segments = 40
	var arc_curve = 55.0
	var slash_parts: Array[ColorRect] = []
	for j in range(arc_segments):
		var t = float(j) / (arc_segments - 1)
		var curve = sin(t * PI) * arc_curve
		var pos = start_pos.lerp(end_pos, t) + side * curve
		var thick = 2 + sin(t * PI) * 14
		var bright = 0.5 + 0.35 * sin(t * PI)
		var part = _make_rect(
			Color(bright, 0.82, 1.0, 0.9),
			Vector2(5, thick)
		)
		part.position = pos
		part.rotation = dash_dir.angle()
		part.modulate.a = 0.0
		get_parent().add_child(part)
		slash_parts.append(part)

	# arc reveal: progressive fade in, then all fade out together
	var reveal_duration = 0.12
	for j in range(arc_segments):
		var part = slash_parts[j]
		var delay = float(j) / (arc_segments - 1) * reveal_duration
		var at := create_tween()
		at.tween_property(part, "modulate:a", 0.85, 0.03).set_delay(delay)
		at.tween_property(part, "modulate:a", 0.0, 0.35)
		at.tween_callback(part.queue_free)

	# wind burst along path
	for _i in range(20):
		var p = _make_rect(
			Color(0.5, 0.78, 1.0, randf_range(0.3, 0.6)),
			Vector2(randf_range(2, 4), randf_range(2, 4))
		)
		p.position = start_pos + dash_dir * randf_range(0, dash_dist) + side * randf_range(-40, 40)
		get_parent().add_child(p)
		var pt := create_tween().set_parallel(true)
		pt.tween_property(p, "position", p.position + side * randf_range(-40, 40), randf_range(0.15, 0.3))
		pt.tween_property(p, "modulate:a", 0.0, randf_range(0.15, 0.35))
		pt.tween_callback(p.queue_free)

	_hit_line(start_pos, end_pos, 40, 50)

	# finishing impact burst
	await get_tree().create_timer(0.3).timeout
	var ring = _make_rect(Color(0.5, 0.78, 1.0, 0.45), Vector2(4, 4))
	ring.position = end_pos
	get_parent().add_child(ring)
	var rt := create_tween().set_parallel(true)
	rt.tween_property(ring, "scale", Vector2(35, 35), 0.3)
	rt.tween_property(ring, "modulate:a", 0.0, 0.3)
	rt.tween_callback(ring.queue_free)

	for _i in range(20):
		var spark = _make_rect(Color(0.55, 0.85, 1.0, 0.9), Vector2(3, 3))
		spark.position = end_pos
		get_parent().add_child(spark)
		var sd = Vector2.RIGHT.rotated(randf_range(0, TAU))
		var st := create_tween().set_parallel(true)
		st.tween_property(spark, "position", end_pos + sd * randf_range(25, 70), randf_range(0.1, 0.25))
		st.tween_property(spark, "modulate:a", 0.0, 0.2)
		st.tween_callback(spark.queue_free)

	_hit_line(start_pos, end_pos, 35, 50)


func _spell_aaa_mu() -> void:
	## 薇拉娜的凋零之种 — 向所有敌人植入毒种，死亡传染
	var enemies = get_tree().get_nodes_in_group("enemy")
	for enemy in enemies:
		if enemy is Node2D:
			var seed_marker = _make_rect(Color(0.2, 0.9, 0.1, 0.8), Vector2(12, 12))
			seed_marker.position = enemy.global_position + Vector2(0, -20)
			get_parent().add_child(seed_marker)
			# 脉冲标记
			_pulse(seed_marker, 0.5, 1.5, 0.3)
			# 持续伤害
			_repeat_damage_at(enemy.global_position, 0.8, 10, 30, 4.0)


func _spell_aaa_shui() -> void:
	## 玛洛琳的深渊之喉 — 漩涡拖拽敌人向中心
	var vortex_center = mouse_target
	var vortex = _make_rect(Color(0.1, 0.3, 0.8, 0.4), Vector2(160, 160))
	vortex.position = vortex_center
	get_parent().add_child(vortex)
	_pulse(vortex, 0.8, 1.2, 0.2)

	# 拖拽敌人
	for i in range(8):
		await get_tree().create_timer(0.2).timeout
		for enemy in get_tree().get_nodes_in_group("enemy"):
			if enemy is Node2D:
				var dist = enemy.global_position.distance_to(vortex_center)
				if dist < 120 and dist > 10:
					var pull = (vortex_center - enemy.global_position).normalized() * 20
					enemy.global_position += pull
				if dist < 80:
					enemy.take_damage(8)

	_cleanup_after(vortex, 3.0)


func _spell_aaa_huo() -> void:
	## 格鲁夫的阳炎冲击 — 天降火柱，中心击飞
	var target = mouse_target

	# 预警圈
	var warn = _make_rect(Color(1.0, 0.3, 0.0, 0.3), Vector2(80, 80))
	warn.position = target
	get_parent().add_child(warn)
	_pulse(warn, 0.5, 1.5, 0.3)

	await get_tree().create_timer(0.6).timeout
	warn.queue_free()

	# 火柱
	var pillar = _make_rect(Color(1.0, 0.2, 0.0, 0.8), Vector2(80, 200))
	pillar.position = target
	get_parent().add_child(pillar)
	pillar.scale = Vector2(0.3, 0.0)
	var t := create_tween().set_parallel(true)
	t.tween_property(pillar, "scale", Vector2(1.2, 1.5), 0.3).set_ease(Tween.EASE_OUT)
	t.tween_property(pillar, "modulate:a", 0.0, 0.5).set_delay(0.2)
	t.chain().tween_callback(pillar.queue_free)

	_damage_in_circle(target, 40, 60)
	# 击飞中心敌人
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy is Node2D and enemy.global_position.distance_to(target) < 30:
			var knock = (enemy.global_position - target).normalized() * 100
			if knock == Vector2.ZERO:
				knock = Vector2.UP * 100
			enemy.global_position += knock


func _spell_aaa_tu() -> void:
	## 德拉科的岩石棺 — 禁锢单个最近敌人
	var closest: Node2D = null
	var closest_dist = 200.0
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy is Node2D:
			var d = enemy.global_position.distance_to(mouse_target)
			if d < closest_dist:
				closest_dist = d
				closest = enemy

	if closest:
		var coffin = _make_rect(Color(0.5, 0.3, 0.1, 0.9), Vector2(50, 60))
		coffin.position = closest.global_position
		get_parent().add_child(coffin)
		coffin.scale = Vector2(0.0, 0.0)
		var t := create_tween()
		t.tween_property(coffin, "scale", Vector2(1.0, 1.0), 0.3).set_ease(Tween.EASE_OUT)
		_repeat_damage_at(closest.global_position, 0.5, 15, 10, 2.5)
		_cleanup_after(coffin, 2.5)


# ===== ABC: 三异混合 =====

func _spell_abc_jin_mu_shui() -> void:
	## 青莲 — 莲花绽放推挤 + 剑刃爆发 + 碎片残留
	var center = position
	# 莲花外扩
	for i in range(6):
		var petal = _make_rect(Color(0.3, 0.7, 0.5, 0.6), Vector2(30, 60))
		petal.position = center
		petal.rotation = i * PI / 3 + PI / 2
		petal.pivot_offset = Vector2(15, -40)
		get_parent().add_child(petal)
		var t := create_tween().set_parallel(true)
		t.tween_property(petal, "pivot_offset", Vector2(15, -100), 0.8)
		t.tween_property(petal, "modulate:a", 0.0, 0.8)
		t.chain().tween_callback(petal.queue_free)

	await get_tree().create_timer(0.4).timeout
	# 金刃爆发
	for i in range(12):
		var blade = _make_rect(Color(0.6, 0.85, 1.0), Vector2(4, 30))
		blade.position = center
		blade.rotation = i * PI / 6
		get_parent().add_child(blade)
		var t := create_tween()
		t.tween_property(blade, "position", center + Vector2.RIGHT.rotated(i * PI / 6) * 150, 0.4)
		t.tween_callback(blade.queue_free)

	_damage_in_circle(center, 150, 45)


func _spell_abc_jin_mu_huo() -> void:
	## 艾琳的荆棘之誓 — 金壁格挡 + 火焰藤蔓反击
	# 金壁
	var barrier = _make_rect(Color(0.6, 0.85, 1.0, 0.5), Vector2(80, 80))
	barrier.position = position
	get_parent().add_child(barrier)
	var t := create_tween().set_parallel(true)
	t.tween_property(barrier, "scale", Vector2(1.3, 1.3), 0.3).from(Vector2(0.5, 0.5))
	t.tween_property(barrier, "modulate:a", 0.0, 0.6).set_delay(0.3)
	t.chain().tween_callback(barrier.queue_free)

	# 火焰藤蔓射向周围敌人
	await get_tree().create_timer(0.2).timeout
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy is Node2D and enemy.global_position.distance_to(position) < 250:
			var vine = _make_rect(Color(1.0, 0.3, 0.0, 0.7), Vector2(6, 30))
			vine.position = position
			vine.rotation = (enemy.global_position - position).angle()
			get_parent().add_child(vine)
			var vt := create_tween()
			vt.tween_property(vine, "position", enemy.global_position, 0.3)
			vt.tween_callback(func():
				enemy.take_damage(20)
				vine.queue_free()
			)


func _spell_abc_jin_mu_tu() -> void:
	## 喀兰的战争图腾 — 图腾诱敌 + 周期性脉冲AOE
	var totem = _make_rect(Color(0.7, 0.6, 0.2), Vector2(24, 50))
	totem.position = mouse_target
	get_parent().add_child(totem)
	totem.scale = Vector2(0.0, 0.0)
	var t := create_tween()
	t.tween_property(totem, "scale", Vector2(1.0, 1.0), 0.2).set_ease(Tween.EASE_OUT)

	# 周期性地刺脉冲
	for i in range(4):
		await get_tree().create_timer(0.6).timeout
		var ring = _make_rect(Color(0.6, 0.4, 0.1, 0.4), Vector2(100, 100))
		ring.position = totem.global_position
		get_parent().add_child(ring)
		var rt := create_tween().set_parallel(true)
		rt.tween_property(ring, "scale", Vector2(1.5, 1.5), 0.3).from(Vector2(0.5, 0.5))
		rt.tween_property(ring, "modulate:a", 0.0, 0.3)
		rt.chain().tween_callback(ring.queue_free)
		_damage_in_circle(totem.global_position, 80, 12)

	_cleanup_after(totem, 3.0)


func _spell_abc_jin_shui_huo() -> void:
	## 逐风葬 — 熔金环收束穿刺
	var center = mouse_target
	var ring_radius = 120.0
	var rings: Array[ColorRect] = []
	for i in range(12):
		var bit = _make_rect(Color(1.0, 0.5, 0.2, 0.8), Vector2(6, 6))
		bit.position = center + Vector2.RIGHT.rotated(i * PI / 6) * ring_radius
		get_parent().add_child(bit)
		rings.append(bit)

	await get_tree().create_timer(0.3).timeout

	# 收束
	for bit in rings:
		var t := create_tween()
		t.tween_property(bit, "position", center, 0.4).set_ease(Tween.EASE_IN)
		t.tween_callback(bit.queue_free)

	await get_tree().create_timer(0.4).timeout
	_damage_in_circle(center, 40, 55)  # 中心高伤害


func _spell_abc_jin_shui_tu() -> void:
	## 冰天百华葬 — 降雪 + 冰花绽放
	var center = mouse_target
	for i in range(20):
		var snow = _make_rect(Color(0.7, 0.85, 1.0, 0.7), Vector2(6, 6))
		var offset = Vector2(randf_range(-80, 80), randf_range(-80, 80))
		snow.position = center + offset + Vector2(0, -60)
		get_parent().add_child(snow)
		var t := create_tween()
		t.tween_property(snow, "position", center + offset, 0.6 + randf() * 0.4)
		t.tween_callback(func():
			# 落地绽开冰花
			var flower = _make_rect(Color(0.6, 0.8, 1.0, 0.5), Vector2(20, 20))
			flower.position = snow.position
			get_parent().add_child(flower)
			var ft := create_tween().set_parallel(true)
			ft.tween_property(flower, "scale", Vector2(1.5, 1.5), 0.3).from(Vector2(0.2, 0.2))
			ft.tween_property(flower, "modulate:a", 0.0, 0.4)
			ft.chain().tween_callback(flower.queue_free)
			_damage_in_circle(snow.global_position, 25, 8)
			snow.queue_free()
		)

	await get_tree().create_timer(1.5).timeout
	_damage_in_circle(center, 80, 20)


func _spell_abc_jin_huo_tu() -> void:
	## 砂弹 — 土壳破片手雷，命中后风裹土片四射
	var bomb = _make_rect(Color(0.55, 0.4, 0.2), Vector2(18, 18))
	bomb.position = position
	get_parent().add_child(bomb)
	var target = mouse_target
	var t := create_tween()
	t.tween_property(bomb, "position", target, 0.45)
	t.tween_callback(func():
		_explosion(target, 30, 10, Color(0.7, 0.55, 0.3))
		# 破片四射
		for i in range(14):
			var frag = _make_rect(Color(0.6, 0.45, 0.25, 0.8), Vector2(4, 8))
			frag.position = target
			frag.rotation = i * PI / 7
			get_parent().add_child(frag)
			var ft := create_tween()
			ft.tween_property(frag, "position", target + Vector2.RIGHT.rotated(i * PI / 7 + randf_range(-0.1, 0.1)) * randf_range(60, 120), 0.3)
			ft.parallel().tween_property(frag, "modulate:a", 0.0, 0.35)
			ft.tween_callback(frag.queue_free)
		_damage_in_circle(target, 100, 35)
		bomb.queue_free()
	)


func _spell_abc_mu_shui_huo() -> void:
	## 古树的遗胶 — 燃烧树脂雨，叠加灼烧
	var center = mouse_target
	for i in range(15):
		var drop = _make_rect(Color(0.8, 0.4, 0.0, 0.7), Vector2(8, 12))
		drop.position = center + Vector2(randf_range(-70, 70), randf_range(-70, 70) - 60)
		get_parent().add_child(drop)
		var t := create_tween()
		t.tween_property(drop, "position", drop.position + Vector2(0, 80), 0.3 + randf() * 0.3)
		t.tween_callback(func():
			_damage_in_circle(drop.global_position, 20, 6)
			drop.queue_free()
		)

	# 地面残留燃烧
	await get_tree().create_timer(0.5).timeout
	var pool = _make_rect(Color(1.0, 0.3, 0.0, 0.3), Vector2(140, 140))
	pool.position = center
	get_parent().add_child(pool)
	_repeat_damage(pool, 0.5, 5, 30, 3.0)


func _spell_abc_mu_shui_tu() -> void:
	## 翠息 — 治疗图腾 + 扩散光圈
	var totem = _make_rect(Color(0.2, 0.8, 0.4), Vector2(16, 40))
	totem.position = mouse_target
	get_parent().add_child(totem)

	for i in range(5):
		await get_tree().create_timer(0.5).timeout
		var ring = _make_rect(Color(0.1, 0.9, 0.4, 0.25), Vector2(100, 100))
		ring.position = totem.global_position
		get_parent().add_child(ring)
		var rt := create_tween().set_parallel(true)
		rt.tween_property(ring, "scale", Vector2(2.0, 2.0), 0.8).from(Vector2(0.3, 0.3))
		rt.tween_property(ring, "modulate:a", 0.0, 0.8)
		rt.chain().tween_callback(ring.queue_free)

	_cleanup_after(totem, 3.0)


func _spell_abc_mu_huo_tu() -> void:
	## 未亡者的回声 — 木炭傀儡追踪自爆
	var puppet = _make_rect(Color(0.2, 0.15, 0.1), Vector2(22, 22))
	puppet.position = position
	get_parent().add_child(puppet)

	# 找最近敌人追踪
	var closest: Node2D = null
	var closest_dist = INF
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy is Node2D:
			var d = enemy.global_position.distance_to(position)
			if d < closest_dist:
				closest_dist = d
				closest = enemy

	if closest:
		var t := create_tween()
		t.tween_property(puppet, "position", closest.global_position, 0.8)
		t.tween_callback(func():
			_explosion(puppet.global_position, 80, 35, Color(1.0, 0.4, 0.0))
			puppet.queue_free()
		)
	else:
		_cleanup_after(puppet, 2.0)


func _spell_abc_shui_huo_tu() -> void:
	## 第三十条守则 — 地面塌陷 + 熔岩柱喷发 + 熔岩池
	var center = mouse_target

	# 地面塌陷预警
	var sink = _make_rect(Color(0.3, 0.2, 0.1, 0.4), Vector2(120, 120))
	sink.position = center
	get_parent().add_child(sink)
	var st := create_tween()
	st.tween_property(sink, "scale", Vector2(0.8, 0.8), 0.8).from(Vector2(1.2, 1.2))
	st.tween_callback(sink.queue_free)

	await get_tree().create_timer(0.8).timeout

	# 熔岩柱喷发
	var pillar = _make_rect(Color(1.0, 0.2, 0.0, 0.9), Vector2(60, 180))
	pillar.position = center
	get_parent().add_child(pillar)
	pillar.scale = Vector2(0.2, 0.0)
	var pt := create_tween().set_parallel(true)
	pt.tween_property(pillar, "scale", Vector2(1.0, 1.5), 0.25).set_ease(Tween.EASE_OUT)
	pt.tween_property(pillar, "modulate:a", 0.0, 0.6).set_delay(0.2)
	pt.chain().tween_callback(pillar.queue_free)

	_damage_in_circle(center, 50, 50)

	# 残留熔岩池
	var pool = _make_rect(Color(1.0, 0.3, 0.0, 0.35), Vector2(100, 100))
	pool.position = center
	get_parent().add_child(pool)
	_repeat_damage(pool, 0.4, 8, 30, 3.0)


# ==================== 辅助方法 ====================

func _make_rect(color: Color, size: Vector2) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.size = size
	rect.pivot_offset = size / 2
	return rect


func _explosion(at: Vector2, radius: float, damage: float, color: Color) -> void:
	var circle = _make_rect(color, Vector2(radius * 2, radius * 2))
	circle.position = at
	get_parent().add_child(circle)
	var t := create_tween().set_parallel(true)
	t.tween_property(circle, "scale", Vector2(1.5, 1.5), 0.3).from(Vector2(0.3, 0.3))
	t.tween_property(circle, "modulate:a", 0.0, 0.3)
	t.chain().tween_callback(circle.queue_free)
	_damage_in_circle(at, radius, damage)


func _pulse(node: Control, lo: float, hi: float, duration: float) -> void:
	var t := create_tween().set_loops()
	t.tween_property(node, "scale", Vector2(hi, hi), duration).from(Vector2(lo, lo))
	t.tween_property(node, "scale", Vector2(lo, lo), duration)


func _cleanup_after(node: Node, delay: float) -> void:
	var t := Timer.new()
	t.wait_time = delay
	t.one_shot = true
	t.autostart = true
	node.add_child(t)
	t.timeout.connect(node.queue_free)


func _repeat_damage(node: Control, interval: float, dmg: float, radius: float, total: float) -> void:
	var elapsed := 0.0
	var timer := Timer.new()
	timer.wait_time = interval
	timer.autostart = true
	node.add_child(timer)
	timer.timeout.connect(func():
		elapsed += interval
		if elapsed > total:
			timer.queue_free()
			node.queue_free()
			return
		_damage_in_circle(node.global_position, radius, dmg)
	)


func _repeat_damage_at(pos: Vector2, interval: float, dmg: float, radius: float, total: float) -> void:
	var dummy = _make_rect(Color(0, 0, 0, 0), Vector2(1, 1))
	dummy.position = pos
	get_parent().add_child(dummy)
	_repeat_damage(dummy, interval, dmg, radius, total)


func _damage_in_circle(at: Vector2, radius: float, damage: float) -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy is Node2D and enemy.global_position.distance_to(at) < radius:
			enemy.take_damage(damage)


func _hit_line(start: Vector2, end: Vector2, damage: float, width: float) -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy is Node2D:
			var p = enemy.global_position
			var line = end - start
			var line_len = line.length()
			if line_len < 0.01:
				continue
			var t = clamp((p - start).dot(line) / (line_len * line_len), 0.0, 1.0)
			var closest = start + line * t
			if p.distance_to(closest) < width:
				enemy.take_damage(damage)


func _hit_along_path(node: Node, offset: Vector2, damage: float, radius: float) -> void:
	# 简单：在路径终点造成范围伤害
	var end_pos = node.position + offset
	await get_tree().create_timer(0.35).timeout
	_damage_in_circle(end_pos, radius, damage)


func _flash_player(color: Color, duration: float) -> void:
	var sprite = $Sprite
	var t := create_tween()
	t.tween_property(sprite, "modulate", color, 0.1)
	t.tween_property(sprite, "modulate", Color.WHITE, duration)
func _shoot_projectile() -> void:
	if not can_shoot:
		return
	can_shoot = false
	var t := Timer.new()
	t.wait_time = SHOOT_COOLDOWN
	t.one_shot = true
	t.autostart = true
	add_child(t)
	t.timeout.connect(func(): can_shoot = true; t.queue_free())

	var bolt = _make_rect(Color(0.7, 0.7, 0.8), Vector2(6, 16))
	bolt.position = position
	bolt.rotation = (mouse_target - position).angle()
	get_parent().add_child(bolt)
	var end = position + (mouse_target - position).normalized() * 500
	var tw := create_tween()
	tw.tween_property(bolt, "position", end, 0.12)
	tw.tween_callback(bolt.queue_free)
	_hit_line(position, end, SHOOT_DAMAGE, 15)



# ==================== 技能名显示 ====================

func _get_spell_name(combo: Array) -> String:
	var key = ""
	for e in combo:
		key += str(e)
	match key:
		"1": return "风刃术"
		"2": return "飘叶术"
		"3": return "水流术"
		"4": return "火弹术"
		"5": return "地刺术"
		"11": return "双风刃"
		"22": return "双飘叶"
		"33": return "双水流"
		"44": return "大火弹"
		"55": return "群地刺"
		"14", "41": return "火舞旋风"
		"13", "31": return "岚"
		"12", "21": return "叶刃"
		"15", "51": return "沙尘暴"
		"45", "54": return "熔岩喷射"
		"34", "43": return "蒸汽爆"
		"23", "32": return "生命之泉"
		"24", "42": return "燃烧之种"
		"35", "53": return "流沙陷阱"
		"25", "52": return "荆棘大地"
		"111": return "赛琳娅的断罪飞翔"
		"222": return "薇拉娜的凋零之种"
		"333": return "玛洛琳的深渊之喉"
		"444": return "格鲁夫的阳炎冲击"
		"555": return "德拉科的岩石棺"
		"123", "132", "213", "231", "312", "321": return "青莲"
		"124", "142", "214", "241", "412", "421": return "艾琳的荆棘之誓"
		"125", "152", "215", "251", "512", "521": return "喀兰的战争图腾"
		"134", "143", "314", "341", "413", "431": return "逐风葬"
		"135", "153", "315", "351", "513", "531": return "冰天百华葬"
		"145", "154", "415", "451", "514", "541": return "砂弹"
		"234", "243", "324", "342", "423", "432": return "古树的遗胶"
		"235", "253", "325", "352", "523", "532": return "翠息"
		"245", "254", "425", "452", "524", "542": return "未亡者的回声"
		"345", "354", "435", "453", "534", "543": return "第三十条守则"
		_: return ""

func _get_element_string(combo: Array) -> String:
	var names = {"1": "风", "2": "木", "3": "水", "4": "火", "5": "土"}
	var parts: Array[String] = []
	for e in combo:
		parts.append(names[str(e)])
	return " + ".join(parts)

func _show_spell_label(spell_name: String, elements: String) -> void:
	if spell_name.is_empty():
		return
	var label := Label.new()
	label.text = spell_name + "\n" + elements
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	label.position = Vector2(1920 / 2 - 250, 1080 / 2 + 50)
	label.size = Vector2(500, 50)
	hud.add_child(label)
	# 同时更新持久 HUD 标签
	if spell_name_hud:
		spell_name_hud.text = spell_name + "  [" + elements + "]"
	var t := create_tween().set_parallel(true)
	t.tween_property(label, "position:y", 1080 / 2 - 30, 0.8)
	t.tween_property(label, "modulate:a", 0.0, 0.6).set_delay(0.4)
	t.chain().tween_callback(label.queue_free)

# ==================== HUD ====================

func _update_hud() -> void:
	var names = {1: "风", 2: "木", 3: "水", 4: "火", 5: "土"}
	var colors = {
		1: Color(0.6, 0.85, 1.0),
		2: Color(0.2, 0.8, 0.3),
		3: Color(0.2, 0.4, 0.9),
		4: Color(1.0, 0.4, 0.1),
		5: Color(0.6, 0.35, 0.15),
	}
	for i in range(MAX_ELEMENTS):
		if i < element_buffer.size():
			var e = element_buffer[i]
			element_labels[i].text = names[e]
			element_labels[i].modulate = colors[e]
		else:
			element_labels[i].text = ""
			element_labels[i].modulate = Color(0.3, 0.3, 0.3)
