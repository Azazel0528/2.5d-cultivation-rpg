extends Node3D

const MAP_SIZE: int = 512
const WORLD_SIZE: float = 30.0
const PAINT_RADIUS: float = 25.0
const PLAYER_SPEED: float = 5.0
const CAMERA_OFFSET: Vector3 = Vector3(0, 12, 12)
const ENEMY_COUNT: int = 5
const ENEMY_SPEED: float = 2.0
const ENEMY_PAINT_RADIUS: float = 15.0

var paint_texture: ImageTexture
var paint_image: Image
var player_pos: Vector2 = Vector2(0, 0)
var is_painting: bool = false
var enemies: Array = []

@onready var ground: MeshInstance3D = $Ground
@onready var player: MeshInstance3D = $Player
@onready var camera_3d: Camera3D = $Camera3D
@onready var enemies_node: Node3D = $Enemies
@onready var coverage_label: Label = $CanvasLayer/TopPanel/CoverageLabel
@onready var sha_label: Label = $CanvasLayer/TopPanel/ShaLabel
@onready var reset_button: Button = $CanvasLayer/TopPanel/ResetButton

func _ready() -> void:
	_setup_materials()
	_init_paint_texture()
	_spawn_sha_clusters()
	_spawn_enemies()
	_update_display()
	reset_button.pressed.connect(_on_reset_pressed)

func _setup_materials() -> void:
	var player_mat: StandardMaterial3D = StandardMaterial3D.new()
	player_mat.albedo_color = Color(0.3, 0.8, 1.0)
	player_mat.metallic = 0.3
	player_mat.roughness = 0.4
	player.material_override = player_mat

func _init_paint_texture() -> void:
	paint_image = Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGBA8)
	paint_image.fill(Color(0.25, 0.25, 0.3, 1.0))
	
	paint_texture = ImageTexture.create_from_image(paint_image)
	
	var ground_mat: StandardMaterial3D = StandardMaterial3D.new()
	ground_mat.albedo_texture = paint_texture
	ground_mat.metallic = 0.0
	ground_mat.roughness = 1.0
	ground.material_override = ground_mat

func _spawn_sha_clusters() -> void:
	var sha_color: Color = Color(0.6, 0.15, 0.25, 1.0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	
	var cluster_count: int = 4
	var cluster_radius: int = 60
	
	for i in range(cluster_count):
		var cx: int = rng.randi_range(80, MAP_SIZE - 80)
		var cy: int = rng.randi_range(80, MAP_SIZE - 80)
		
		for x in range(cx - cluster_radius, cx + cluster_radius):
			for y in range(cy - cluster_radius, cy + cluster_radius):
				if x < 0 or x >= MAP_SIZE or y < 0 or y >= MAP_SIZE:
					continue
				var dx: float = float(x - cx)
				var dy: float = float(y - cy)
				var dist: float = sqrt(dx * dx + dy * dy)
				if dist < cluster_radius:
					var falloff: float = 1.0 - dist / cluster_radius
					if rng.randf() < falloff * 0.8:
						paint_image.set_pixel(x, y, sha_color)
	
	paint_texture.update(paint_image)

func _spawn_enemies() -> void:
	for child in enemies_node.get_children():
		child.queue_free()
	enemies.clear()
	
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	
	var enemy_mat: StandardMaterial3D = StandardMaterial3D.new()
	enemy_mat.albedo_color = Color(0.8, 0.2, 0.3)
	enemy_mat.metallic = 0.3
	enemy_mat.roughness = 0.4
	
	for i in range(ENEMY_COUNT):
		var enemy: MeshInstance3D = MeshInstance3D.new()
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radius = 0.25
		sphere.height = 0.5
		sphere.material = enemy_mat
		enemy.mesh = sphere
		
		var half_world: float = WORLD_SIZE * 0.4
		var pos: Vector2 = Vector2(
			rng.randf_range(-half_world, half_world),
			rng.randf_range(-half_world, half_world)
		)
		enemy.position = Vector3(pos.x, 0.4, pos.y)
		enemies_node.add_child(enemy)
		
		var dir: float = rng.randf() * TAU
		enemies.append({
			"node": enemy,
			"pos": pos,
			"dir": Vector2(cos(dir), sin(dir)),
			"change_timer": 0.0
		})

func _process(delta: float) -> void:
	_handle_player_move(delta)
	_handle_painting()
	_handle_enemies(delta)
	_update_camera()
	_check_input()

func _handle_player_move(delta: float) -> void:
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
		player_pos += Vector2(world_move.x, world_move.z) * PLAYER_SPEED * delta
		
		var half_world: float = WORLD_SIZE * 0.5 - 0.5
		player_pos.x = clamp(player_pos.x, -half_world, half_world)
		player_pos.y = clamp(player_pos.y, -half_world, half_world)
		
		player.position.x = player_pos.x
		player.position.z = player_pos.y

func _check_input() -> void:
	is_painting = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func _handle_painting() -> void:
	if not is_painting:
		return
	
	_paint_at_position(player_pos, PAINT_RADIUS, Color(0.3, 0.85, 1.0, 1.0))

func _handle_enemies(delta: float) -> void:
	var sha_color: Color = Color(0.6, 0.15, 0.25, 1.0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	
	for enemy in enemies:
		enemy.change_timer -= delta
		if enemy.change_timer <= 0:
			enemy.dir = Vector2(rng.randf() - 0.5, rng.randf() - 0.5).normalized()
			enemy.change_timer = rng.randf_range(1.0, 3.0)
		
		enemy.pos += enemy.dir * ENEMY_SPEED * delta
		
		var half_world: float = WORLD_SIZE * 0.45
		if enemy.pos.x < -half_world or enemy.pos.x > half_world:
			enemy.dir.x *= -1
			enemy.pos.x = clamp(enemy.pos.x, -half_world, half_world)
		if enemy.pos.y < -half_world or enemy.pos.y > half_world:
			enemy.dir.y *= -1
			enemy.pos.y = clamp(enemy.pos.y, -half_world, half_world)
		
		enemy.node.position.x = enemy.pos.x
		enemy.node.position.z = enemy.pos.y
		
		_paint_at_position(enemy.pos, ENEMY_PAINT_RADIUS, sha_color)

func _paint_at_position(world_pos: Vector2, radius: float, color: Color) -> void:
	var center: Vector2i = _world_to_texture(world_pos)
	var radius_sq: float = radius * radius
	
	var min_x: int = maxi(0, center.x - int(radius))
	var max_x: int = mini(MAP_SIZE - 1, center.x + int(radius))
	var min_y: int = maxi(0, center.y - int(radius))
	var max_y: int = mini(MAP_SIZE - 1, center.y + int(radius))
	
	var changed: bool = false
	for x in range(min_x, max_x + 1):
		for y in range(min_y, max_y + 1):
			var dx: float = float(x - center.x)
			var dy: float = float(y - center.y)
			if dx * dx + dy * dy <= radius_sq:
				paint_image.set_pixel(x, y, color)
				changed = true
	
	if changed:
		paint_texture.update(paint_image)
		_update_display()

func _world_to_texture(world_pos: Vector2) -> Vector2i:
	var tx: int = int((world_pos.x + WORLD_SIZE * 0.5) / WORLD_SIZE * MAP_SIZE)
	var ty: int = int((world_pos.y + WORLD_SIZE * 0.5) / WORLD_SIZE * MAP_SIZE)
	return Vector2i(clampi(tx, 0, MAP_SIZE - 1), clampi(ty, 0, MAP_SIZE - 1))

func _update_camera() -> void:
	camera_3d.global_position = Vector3(player_pos.x, 0, player_pos.y) + CAMERA_OFFSET
	camera_3d.look_at(Vector3(player_pos.x, 0, player_pos.y), Vector3.UP)

func _update_display() -> void:
	var purified_color: Color = Color(0.3, 0.85, 1.0, 1.0)
	var sha_color: Color = Color(0.6, 0.15, 0.25, 1.0)
	
	var purified: int = 0
	var sha: int = 0
	
	for x in range(0, MAP_SIZE, 4):
		for y in range(0, MAP_SIZE, 4):
			var c: Color = paint_image.get_pixel(x, y)
			if c == purified_color:
				purified += 16
			elif c == sha_color:
				sha += 16
	
	var total: int = MAP_SIZE * MAP_SIZE
	var coverage: float = float(purified) / float(total) * 100.0
	var sha_percent: float = float(sha) / float(total) * 100.0
	
	coverage_label.text = "净化率：%.1f%%" % coverage
	sha_label.text = "煞气：%.1f%%" % sha_percent

func _on_reset_pressed() -> void:
	player_pos = Vector2(0, 0)
	player.position.x = 0
	player.position.z = 0
	_init_paint_texture()
	_spawn_sha_clusters()
	_spawn_enemies()
	_update_display()