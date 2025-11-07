extends Node2D
class_name EnemyBase

signal enemy_died(enemy: EnemyBase)
signal enemy_reached_wall(enemy: EnemyBase)

var game_manager: GameManager
var config: Dictionary = {}
var lane_index: int = 0
var spawn_distance: float = 1000.0
var distance_to_wall: float = 1000.0

var max_hp: float = 100.0
var hp: float = 100.0
var move_speed: float = 50.0
var attack_cooldown: float = 1.0
var attack_damage: int = 10
var attack_timer: float = 0.0
var pending_attack_damage: int = 0
var freeze_timer: float = 0.0
var enemy_type: String = "melee"
var collision_radius: float = 16.0

func initialize(manager: GameManager, enemy_data: Dictionary, lane: int, start_distance: float, enemy_id: String) -> void:
	game_manager = manager
	config = enemy_data.duplicate()
	lane_index = lane
	spawn_distance = start_distance
	distance_to_wall = start_distance
	enemy_type = enemy_id
	max_hp = float(config.get("max_hp", 100))
	hp = max_hp
	move_speed = float(config.get("move_speed", 50))
	attack_cooldown = float(config.get("attack_cooldown", 1.0))
	attack_damage = int(config.get("attack_damage", 10))
	attack_timer = 0.0
	pending_attack_damage = 0
	freeze_timer = 0.0
	collision_radius = float(config.get("collision_radius", 16.0))
	update_lane_position()
	queue_redraw()


func update_lane_position() -> void:
	if game_manager == null:
		return
	var x: float = game_manager.get_lane_position(lane_index)
	var y: float = spawn_distance - distance_to_wall
	position = Vector2(x, y)


func pre_attack_tick(delta: float) -> void:
	if hp <= 0:
		return

	if freeze_timer > 0.0:
		freeze_timer = max(freeze_timer - delta, 0.0)
		return

	handle_movement(delta)
	handle_attack_timing(delta)
	queue_redraw()


func handle_movement(delta: float) -> void:
	var speed: float = get_current_move_speed()
	if speed <= 0.0:
		return
	distance_to_wall = max(distance_to_wall - speed * delta, 0.0)
	update_lane_position()
	if is_at_wall():
		emit_signal("enemy_reached_wall", self)


func get_current_move_speed() -> float:
	return move_speed


func is_at_wall() -> bool:
	return distance_to_wall <= 0.0 + 0.001


func handle_attack_timing(delta: float) -> void:
	if not can_attack():
		attack_timer = 0.0
		return
	attack_timer += delta
	if attack_timer >= attack_cooldown:
		attack_timer -= attack_cooldown
		pending_attack_damage += attack_damage


func can_attack() -> bool:
	return is_at_wall()


func resolve_attack() -> int:
	var damage: int = pending_attack_damage
	pending_attack_damage = 0
	return damage


func apply_damage(amount: float) -> void:
	if hp <= 0:
		return
	hp -= amount
	if hp <= 0:
		hp = 0
		on_death()
	else:
		queue_redraw()


func apply_freeze(duration: float) -> void:
	freeze_timer = max(freeze_timer, duration)


func is_dead() -> bool:
	return hp <= 0


func on_death() -> void:
	pending_attack_damage = 0
	emit_signal("enemy_died", self)


func _draw() -> void:
	var color: Color = get_color()
	var radius: float = collision_radius
	draw_circle(Vector2.ZERO, radius, color)
	var hp_ratio: float = 0.0 if max_hp <= 0 else hp / max_hp
	var bar_width: float = 26.0
	var bar_height: float = 3.0
	var bar_color: Color = Color(0.2, 0.8, 0.2)
	var back_color: Color = Color(0.2, 0.2, 0.2)
	var bar_y: float = -radius - 8.0
	draw_rect(Rect2(Vector2(-bar_width * 0.5, bar_y), Vector2(bar_width, bar_height)), back_color)
	draw_rect(Rect2(Vector2(-bar_width * 0.5, bar_y), Vector2(bar_width * hp_ratio, bar_height)), bar_color)


func get_collision_radius() -> float:
	return collision_radius


func get_color() -> Color:
	match enemy_type:
		"archer":
			return Color(0.8, 0.8, 0.2)
		"brute":
			return Color(0.6, 0.3, 0.1)
		"boss":
			return Color(0.8, 0.1, 0.1)
		_:
			return Color(0.4, 0.6, 0.9)
