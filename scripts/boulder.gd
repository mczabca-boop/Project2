extends Node2D
class_name Boulder

var game_manager: GameManager
var lane_index: int = 0
var occupied_width: int = 2
var speed: float = 100.0
var base_damage: float = 60.0
var damage_multiplier: float = 1.0
var cooldown_per_target: float = 0.2
var traveled_distance: float = 0.0
var hit_tracker: Dictionary = {}
var lane_width: float = 20.0

func initialize(manager: GameManager, config: Dictionary, lane: int, multiplier: float) -> void:
	game_manager = manager
	lane_index = lane
	speed = float(config.get("move_speed", 100.0))
	base_damage = float(config.get("base_damage", 60.0))
	damage_multiplier = multiplier
	cooldown_per_target = float(config.get("cooldown_per_target", 0.2))
	lane_width = game_manager.get_lane_width()
	traveled_distance = 0.0
	hit_tracker.clear()
	global_position = Vector2(game_manager.get_lane_position(lane_index), game_manager.get_spawn_distance())
	queue_redraw()


func tick(delta: float) -> void:
	traveled_distance += speed * delta
	global_position = Vector2(game_manager.get_lane_position(lane_index), game_manager.get_spawn_distance() - traveled_distance)
	_update_cooldowns(delta)
	apply_hits(delta)
	if traveled_distance >= game_manager.get_spawn_distance() + 50.0:
		game_manager.unregister_boulder(self)


func _update_cooldowns(delta: float) -> void:
	var to_remove: Array = []
	for enemy_id in hit_tracker.keys():
		if not is_instance_id_valid(enemy_id):
			to_remove.append(enemy_id)
			continue
		var remaining: float = float(hit_tracker[enemy_id]) - delta
		if remaining <= 0.0:
			to_remove.append(enemy_id)
		else:
			hit_tracker[enemy_id] = remaining
	for enemy_id in to_remove:
		hit_tracker.erase(enemy_id)


func apply_hits(delta: float) -> void:
	var enemies: Array = game_manager.get_enemies()
	var tolerance: float = speed * delta + 10.0
	for enemy in enemies:
		if enemy == null:
			continue
		if not is_instance_valid(enemy) or enemy.is_dead():
			continue
		if abs(enemy.lane_index - lane_index) >= occupied_width:
			continue
		var vertical_delta: float = abs(enemy.distance_to_wall - traveled_distance)
		if vertical_delta > tolerance:
			continue
		var enemy_id: int = enemy.get_instance_id()
		if hit_tracker.has(enemy_id):
			continue
		enemy.apply_damage(base_damage * damage_multiplier)
		hit_tracker[enemy_id] = cooldown_per_target


func _draw() -> void:
	var radius: float = lane_width * occupied_width * 0.5
	var body_color: Color = Color(0.55, 0.42, 0.28)
	var edge_color: Color = Color(0.35, 0.25, 0.15)
	draw_circle(Vector2.ZERO, radius, body_color)
	draw_circle(Vector2.ZERO, radius, edge_color, 2.0)
