extends Node2D

## 白盒场景管理器

const ENEMY_SCENE := preload("res://scenes/spells/dummy_enemy.tscn")


func _ready() -> void:
	_setup_ground()
	_spawn_enemies()


func _setup_ground() -> void:
	var ground := ColorRect.new()
	ground.name = "Ground"
	ground.color = Color(0.15, 0.15, 0.17)
	ground.size = Vector2(1920, 1080)
	ground.position = -ground.size / 2
	add_child(ground)
	move_child(ground, 0)  # 放在最底层


func _spawn_enemies() -> void:
	var positions := [
		Vector2(250, 0),
		Vector2(450, -120),
		Vector2(-200, 160),
		Vector2(150, -220),
		Vector2(-380, -100),
		Vector2(520, 200),
		Vector2(-450, 80),
		Vector2(320, 300),
	]
	for i in positions.size():
		var enemy = ENEMY_SCENE.instantiate()
		enemy.name = "Enemy" + str(i)
		enemy.position = positions[i]
		add_child(enemy)
