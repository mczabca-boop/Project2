extends Node2D
class_name ProjectileBase

var game_manager: GameManager
var owner_node: Node
var speed: float = 400.0
var damage: float = 10.0
var remaining_pierce: int = 0
var direction: Vector2 = Vector2.ZERO
var hit_radius: float = 10.0
var hit_cooldown: float = 0.0
var hit_targets: Dictionary = {}
var visual_radius: float = 4.0
var visual_color: Color = Color(1, 1, 1)

func configure_base(manager: GameManager, owner_ref: Node, start_position: Vector2, target_position: Vector2, projectile_speed: float, base_damage: float, pierce: int) -> void:
	game_manager = manager
	owner_node = owner_ref
	global_position = start_position
	z_index = 5
	speed = projectile_speed
	damage = base_damage
	remaining_pierce = max(0, int(pierce))
	var offset: Vector2 = target_position - start_position
	direction = offset.normalized() if offset.length_squared() > 0.001 else Vector2.UP
	hit_targets.clear()
	queue_redraw()


func tick(delta: float) -> void:
	if direction == Vector2.ZERO:
		return
	global_position += direction * speed * delta
	on_tick(delta)
	queue_redraw()


func on_tick(_delta: float) -> void:
	pass


func try_hit_enemy(enemy: EnemyBase) -> bool:
	if enemy == null or enemy.is_dead():
		return false
	if hit_targets.has(enemy):
		return false
	var total_radius: float = hit_radius + enemy.get_collision_radius()
	if global_position.distance_to(enemy.global_position) > total_radius:
		return false
	hit_targets[enemy] = true
	on_hit(enemy)
	return true


func on_hit(enemy: EnemyBase) -> void:
	enemy.apply_damage(damage)
	if remaining_pierce > 0:
		remaining_pierce -= 1
	else:
		dispose()


func dispose() -> void:
	remaining_pierce = -1
	if game_manager:
		game_manager.unregister_projectile(self)


func _draw() -> void:
	draw_circle(Vector2.ZERO, visual_radius, visual_color)


func apply_visual_config(data: Dictionary) -> void:
	if data.has("radius"):
		visual_radius = float(data["radius"])
	if data.has("color"):
		var color_value = data["color"]
		if typeof(color_value) == TYPE_STRING:
			visual_color = Color(color_value)
		elif typeof(color_value) == TYPE_COLOR:
			visual_color = color_value
