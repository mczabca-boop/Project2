extends Node2D
class_name TowerBase

var game_manager: GameManager
var config: Dictionary = {}
var attack_cooldown: float = 1.0
var attack_timer: float = 0.0
var damage_penalty_stacks: int = 0
var damage_bonus_stacks: int = 0

func initialize(manager: GameManager, tower_data: Dictionary) -> void:
	game_manager = manager
	config = tower_data.duplicate()
	attack_cooldown = float(config.get("attack_cooldown", 1.0))
	attack_timer = 0.0
	position = Vector2(
		game_manager.get_lane_position(int(config.get("position_lane", 0))),
		game_manager.get_spawn_distance() + 40.0
	)
	queue_redraw()


func tick(delta: float) -> void:
	attack_timer += delta
	if attack_timer >= attack_cooldown:
		if perform_attack():
			attack_timer -= attack_cooldown


func perform_attack() -> bool:
	return false


func apply_upgrade(_upgrade: Dictionary) -> void:
	pass


func get_nearest_enemy() -> EnemyBase:
	var enemies: Array = game_manager.get_enemies()
	if enemies.is_empty():
		return null
	enemies.sort_custom(Callable(game_manager, "_sort_by_distance"))
	return enemies[0]


func compute_damage_multiplier() -> float:
	return pow(0.8, damage_penalty_stacks) * pow(1.6, damage_bonus_stacks)


func get_projectile_spawn_position() -> Vector2:
	return global_position


func _draw() -> void:
	draw_rect(Rect2(Vector2(-8, -8), Vector2(16, 16)), Color(0.6, 0.6, 0.6))
