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
	_trigger_pending_spikes()


# ==================== 法术场景工厂 ====================

const SPELL_SCENES: Dictionary = {
	"1": preload("res://scenes/spells/wind_blade/wind_blade.tscn"),
	"2": preload("res://scenes/spells/drifting_leaves/drifting_leaves.tscn"),
	"3": preload("res://scenes/spells/water_jet/water_jet.tscn"),
	"4": preload("res://scenes/spells/fireball/fireball.tscn"),
	"5": preload("res://scenes/spells/earth_spike/earth_spike.tscn"),
	"11": preload("res://scenes/spells/wind_burst/wind_burst.tscn"),
	"22": preload("res://scenes/spells/poison_miasma/poison_miasma.tscn"),
	"33": preload("res://scenes/spells/ice_tide/ice_tide.tscn"),
	"44": preload("res://scenes/spells/great_fireball/great_fireball.tscn"),
	"55": preload("res://scenes/spells/lava_spray/lava_spray.tscn"),
	"12": preload("res://scenes/spells/leaf_blade/leaf_blade.tscn"),
	"13": preload("res://scenes/spells/ice_storm/ice_storm.tscn"),
	"14": preload("res://scenes/spells/fire_whirlwind/fire_whirlwind.tscn"),
	"15": preload("res://scenes/spells/sandstorm/sandstorm.tscn"),
	"23": preload("res://scenes/spells/life_spring/life_spring.tscn"),
	"24": preload("res://scenes/spells/burning_seed/burning_seed.tscn"),
	"25": preload("res://scenes/spells/thorny_ground/thorny_ground.tscn"),
	"34": preload("res://scenes/spells/steam_burst/steam_burst.tscn"),
	"35": preload("res://scenes/spells/quicksand_trap/quicksand_trap.tscn"),
	# "45": TBD（土豆地雷待实现）
	"111": preload("res://scenes/spells/sin_flight/sin_flight.tscn"),
	"222": preload("res://scenes/spells/wither_seed/wither_seed.tscn"),
	"333": preload("res://scenes/spells/abyss_throat/abyss_throat.tscn"),
	"444": preload("res://scenes/spells/sunflare_strike/sunflare_strike.tscn"),
	"555": preload("res://scenes/spells/stone_coffin/stone_coffin.tscn"),
	"123": preload("res://scenes/spells/green_lotus/green_lotus.tscn"),
	"124": preload("res://scenes/spells/thorns_vow/thorns_vow.tscn"),
	"125": preload("res://scenes/spells/war_totem/war_totem.tscn"),
	"134": preload("res://scenes/spells/wind_burial/wind_burial.tscn"),
	"135": preload("res://scenes/spells/ice_funeral/ice_funeral.tscn"),
	"145": preload("res://scenes/spells/shrapnel_shell/shrapnel_shell.tscn"),
	"234": preload("res://scenes/spells/ancient_resin/ancient_resin.tscn"),
	"235": preload("res://scenes/spells/verdant_breath/verdant_breath.tscn"),
	"245": preload("res://scenes/spells/echoes_of_undying/echoes_of_undying.tscn"),
	"345": preload("res://scenes/spells/rule_30/rule_30.tscn"),
}


func _instantiate_spell(key: String) -> void:
	var scene = SPELL_SCENES.get(key)
	if not scene:
		return
	var spell = scene.instantiate() as SpellBase
	spell.target = mouse_target
	spell.global_position = global_position
	get_parent().add_child(spell)


func _cast_single(e: int) -> void:
	_instantiate_spell(str(e))


func _cast_double(a: int, b: int) -> void:
	_instantiate_spell("%d%d" % [a, b])


func _cast_triple(a: int, b: int, c: int) -> void:
	_instantiate_spell("%d%d%d" % [a, b, c])


func _trigger_pending_spikes() -> void:
	for node in get_tree().get_nodes_in_group("pending_spikes"):
		if is_instance_valid(node) and node.has_method("fire"):
			node.fire(mouse_target)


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

	var bolt := ColorRect.new()
	bolt.color = Color(0.7, 0.7, 0.8)
	bolt.size = Vector2(6, 16)
	bolt.pivot_offset = Vector2(3, 8)
	bolt.position = position
	bolt.rotation = (mouse_target - position).angle()
	get_parent().add_child(bolt)
	var end = position + (mouse_target - position).normalized() * 500
	var tw := create_tween()
	tw.tween_property(bolt, "position", end, 0.12)
	tw.tween_callback(bolt.queue_free)
	_hit_line(position, end, SHOOT_DAMAGE, 15)
	_trigger_pending_spikes()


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
		"55": return "地刺群"
		"14", "41": return "火舞旋风"
		"13", "31": return "岚"
		"12", "21": return "叶刃"
		"15", "51": return "沙尘暴"
		# "45", "54": return "土豆地雷"  # 待实现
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
