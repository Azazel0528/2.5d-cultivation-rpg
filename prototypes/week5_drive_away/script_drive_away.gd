extends Node3D

const GRID_SIZE: int = 30
const CELL_SIZE: float = 1.0
const PAINT_RADIUS: float = 2.5
const PAINT_RATE: float = 0.3
const PLAYER_SPEED: float = 5.0
const CAMERA_OFFSET: Vector3 = Vector3(0, 12, 12)

enum CellState { EMPTY, PURIFIED, SHA }

var grid: Array[Array] = []
var grid_meshes: Array[Array] = []
var player_pos: Vector2 = Vector2(0, 0)
var is_painting: bool = false

@onready var ground: MeshInstance3D = $Ground
@onready var grid_colors: Node3D = $GridColors
@onready var player: MeshInstance3D = $Player
@onready var camera_3d: Camera3D = $Camera3D
@onready var coverage_label: Label = $CanvasLayer/TopPanel/CoverageLabel
@onready var sha_label: Label = $CanvasLayer/TopPanel/ShaLabel
@onready var reset_button: Button = $CanvasLayer/TopPanel/ResetButton

func _ready() -> void:
	_setup_materials()
	_init_grid()
	_spawn_sha()
	_build_grid_meshes()
	_update_display()
	reset_button.pressed.connect(_on_reset_pressed)

func _setup_materials() -> void:
	var ground_mat: StandardMaterial3D = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.2, 0.2, 0.25)
	ground_mat.metallic = 0.0
	ground_mat.roughness = 1.0
	ground.material_override = ground_mat

	var player_mat: StandardMaterial3D = StandardMaterial3D.new()
	player_mat.albedo_color = Color(0.3, 0.8, 1.0)
	player_mat.metallic = 0.3
	player_mat.roughness = 0.4
	player.material_override = player_mat

func _init_grid() -> void:
	grid.clear()
	for x in range(GRID_SIZE):
		var row: Array = []
		for z in range(GRID_SIZE):
			row.append(CellState.EMPTY)
		grid.append(row)

func _spawn_sha() -> void:
	var sha_count: int = int(GRID_SIZE * GRID_SIZE * 0.4)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	
	for i in range(sha_count):
		var x: int = rng.randi_range(0, GRID_SIZE - 1)
		var z: int = rng.randi_range(0, GRID_SIZE - 1)
		grid[x][z] = CellState.SHA

func _build_grid_meshes() -> void:
	for child in grid_colors.get_children():
		child.queue_free()
	
	grid_meshes.clear()
	
	var empty_mat: StandardMaterial3D = StandardMaterial3D.new()
	empty_mat.albedo_color = Color(0.25, 0.25, 0.3)
	empty_mat.metallic = 0.0
	empty_mat.roughness = 1.0
	
	var purified_mat: StandardMaterial3D = StandardMaterial3D.new()
	purified_mat.albedo_color = Color(0.3, 0.85, 1.0)
	purified_mat.metallic = 0.2
	purified_mat.roughness = 0.6
	
	var sha_mat: StandardMaterial3D = StandardMaterial3D.new()
	sha_mat.albedo_color = Color(0.6, 0.15, 0.25)
	sha_mat.metallic = 0.0
	sha_mat.roughness = 0.8
	
	for x in range(GRID_SIZE):
		var row: Array = []
		for z in range(GRID_SIZE):
			var cell: MeshInstance3D = MeshInstance3D.new()
			var plane: PlaneMesh = PlaneMesh.new()
			plane.size = Vector2(CELL_SIZE * 0.98, CELL_SIZE * 0.98)
			
			var state: int = grid[x][z]
			if state == CellState.PURIFIED:
				plane.material = purified_mat
			elif state == CellState.SHA:
				plane.material = sha_mat
			else:
				plane.material = empty_mat
			
			cell.mesh = plane
			var world_pos: Vector3 = _grid_to_world(x, z)
			cell.position = Vector3(world_pos.x, 0.02, world_pos.z)
			grid_colors.add_child(cell)
			row.append(cell)
		grid_meshes.append(row)

func _grid_to_world(gx: int, gz: int) -> Vector3:
	var wx: float = (gx - GRID_SIZE * 0.5 + 0.5) * CELL_SIZE
	var wz: float = (gz - GRID_SIZE * 0.5 + 0.5) * CELL_SIZE
	return Vector3(wx, 0, wz)

func _world_to_grid(pos: Vector3) -> Vector2i:
	var gx: int = floori(pos.x / CELL_SIZE + GRID_SIZE * 0.5)
	var gz: int = floori(pos.z / CELL_SIZE + GRID_SIZE * 0.5)
	return Vector2i(clampi(gx, 0, GRID_SIZE - 1), clampi(gz, 0, GRID_SIZE - 1))

func _process(delta: float) -> void:
	_handle_player_move(delta)
	_handle_painting(delta)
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
		
		var half_grid: float = GRID_SIZE * CELL_SIZE * 0.5 - 0.5
		player_pos.x = clamp(player_pos.x, -half_grid, half_grid)
		player_pos.y = clamp(player_pos.y, -half_grid, half_grid)
		
		player.position.x = player_pos.x
		player.position.z = player_pos.y

func _check_input() -> void:
	is_painting = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func _handle_painting(delta: float) -> void:
	if not is_painting:
		return
	
	var player_world: Vector3 = Vector3(player_pos.x, 0, player_pos.y)
	var paint_radius_sq: float = PAINT_RADIUS * PAINT_RADIUS
	
	for x in range(GRID_SIZE):
		for z in range(GRID_SIZE):
			if grid[x][z] == CellState.PURIFIED:
				continue
			
			var cell_world: Vector3 = _grid_to_world(x, z)
			var dist_sq: float = player_world.distance_squared_to(cell_world)
			
			if dist_sq <= paint_radius_sq:
				grid[x][z] = CellState.PURIFIED
				_update_cell_mesh(x, z)
	
	_update_display()

func _update_cell_mesh(x: int, z: int) -> void:
	var cell: MeshInstance3D = grid_meshes[x][z]
	var state: int = grid[x][z]
	
	var purified_mat: StandardMaterial3D = StandardMaterial3D.new()
	purified_mat.albedo_color = Color(0.3, 0.85, 1.0)
	purified_mat.metallic = 0.2
	purified_mat.roughness = 0.6
	
	var plane: PlaneMesh = cell.mesh
	plane.material = purified_mat

func _update_camera() -> void:
	camera_3d.global_position = Vector3(player_pos.x, 0, player_pos.y) + CAMERA_OFFSET
	camera_3d.look_at(Vector3(player_pos.x, 0, player_pos.y), Vector3.UP)

func _update_display() -> void:
	var total: int = GRID_SIZE * GRID_SIZE
	var purified: int = 0
	var sha: int = 0
	
	for x in range(GRID_SIZE):
		for z in range(GRID_SIZE):
			if grid[x][z] == CellState.PURIFIED:
				purified += 1
			elif grid[x][z] == CellState.SHA:
				sha += 1
	
	var coverage: float = float(purified) / float(total) * 100.0
	var sha_percent: float = float(sha) / float(total) * 100.0
	
	coverage_label.text = "净化率：%.1f%%" % coverage
	sha_label.text = "煞气：%.1f%%" % sha_percent

func _on_reset_pressed() -> void:
	player_pos = Vector2(0, 0)
	player.position.x = 0
	player.position.z = 0
	_init_grid()
	_spawn_sha()
	_build_grid_meshes()
	_update_display()

func _unhandled_input(event: InputEvent) -> void:
	pass