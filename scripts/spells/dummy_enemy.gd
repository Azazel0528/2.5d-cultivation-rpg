extends StaticBody2D

## 白盒测试用木桩敌人

@export var max_hp: float = 50.0
var hp: float

@onready var sprite: ColorRect = $Sprite
@onready var hp_bar: ColorRect = $HPBar


func _ready() -> void:
	hp = max_hp
	add_to_group("enemy")


func take_damage(amount: float) -> void:
	hp -= amount

	# 闪红
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color.RED, 0.05)
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.1)

	# HP 条
	hp_bar.scale.x = max(hp / max_hp, 0.0)

	if hp <= 0:
		# 死亡动画
		var dt := create_tween()
		dt.tween_property(self, "modulate:a", 0.0, 0.3)
		dt.tween_callback(queue_free)
		remove_from_group("enemy")
		set_process(false)


func _process(_delta: float) -> void:
	# HP 条跟随
	hp_bar.scale.x = move_toward(hp_bar.scale.x, max(hp / max_hp, 0.0), 0.1)
