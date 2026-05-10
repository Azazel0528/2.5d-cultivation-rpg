extends Node3D

const MAP_SIZE: int = 512
const WORLD_SIZE: float = 30.0
const PAINT_RADIUS: float = 25.0
const PLAYER_SPEED: float = 5.0
const CAMERA_OFFSET: Vector3 = Vector3(0, 12, 12)

var paint_texture: ImageTexture
var paint_image: Image
var player_pos: Vector2 = Vector2(0, 0)
var is_painting: bool = false
var total_sha_pixels: int = 0

@onready var ground: MeshInstance3D = $Ground
@onready var player: MeshInstance3D = $Player
@onready var camera_3d: Camera3D = $Camera3D
@onready var coverage_label: Label = $CanvasLayer/TopPanel/CoverageLabel
@onready var sha_label: Label = $CanvasLayer/TopPanel/ShaLabel
@onready var reset_button: Button = $CanvasLayer/TopPanel/ResetButton

func _ready() -> void:
	_setup_materials()
	_init_paint_texture()
	_spawn_sha()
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

func _spawn_sha() -> void:
	var sha_color: Color = Color(0.6, 0.15, 0.25, 1.0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	
	total_sha_pixels = 0
	var sha_density: float = 0.4
	
	for x in range(MAP_SIZE):
		for y in range(MAP_SIZE):
			if rng.randf() < sha_density:
				paint_image.set_pixel(x, y, sha_color)
				total_sha_pixels += 1
	
	paint_texture.update(paint_image)

func _process(delta: float) -> void:
	_handle_player_move(delta)
	_handle_painting()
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
	
	var center: Vector2i = _world_to_texture(player_pos)
	var radius_sq: float = PAINT_RADIUS * PAINT_RADIUS
	var purified_color: Color = Color(0.3, 0.85, 1.0, 1.0)
	
	var min_x: int = maxi(0, center.x - int(PAINT_RADIUS))
	var max_x: int = mini(MAP_SIZE - 1, center.x + int(PAINT_RADIUS))
	var min_y: int = maxi(0, center.y - int(PAINT_RADIUS))
	var max_y: int = mini(MAP_SIZE - 1, center.y + int(PAINT_RADIUS))
	
	var changed: bool = false
	for x in range(min_x, max_x + 1):
		for y in range(min_y, max_y + 1):
			var dx: float = float(x - center.x)
			var dy: float = float(y - center.y)
			if dx * dx + dy * dy <= radius_sq:
				var current: Color = paint_image.get_pixel(x, y)
				if current != purified_color:
					paint_image.set_pixel(x, y, purified_color)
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
	_spawn_sha()
	_update_display()