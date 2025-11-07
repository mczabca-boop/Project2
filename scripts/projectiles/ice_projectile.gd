extends ProjectileBase
class_name IceProjectile

var freeze_duration: float = 1.0
var aoe_radius: float = 0.0

func initialize(manager: GameManager, owner_ref: Node, start_position: Vector2, target: EnemyBase, projectile_speed: float, base_damage: float, pierce: int, freeze_time: float, radius: float) -> void:
	var target_position: Vector2 = target.global_position if target else start_position + Vector2(0, -1)
	configure_base(manager, owner_ref, start_position, target_position, projectile_speed, base_damage, pierce)
	freeze_duration = freeze_time
	aoe_radius = radius
	modulate = Color(0.7, 0.9, 1.0, 1.0)
	hit_radius = 12.0


func on_tick(_delta: float) -> void:
	for enemy in game_manager.get_enemies():
		if try_hit_enemy(enemy):
			if remaining_pierce < 0:
				break
	if global_position.y < -200 or global_position.y > game_manager.get_spawn_distance() + 200:
		dispose()


func on_hit(enemy: EnemyBase) -> void:
	enemy.apply_damage(damage)
	enemy.apply_freeze(freeze_duration)
	if aoe_radius > 0.0:
		for other in game_manager.get_enemies():
			if other == enemy:
				continue
			if other == null or other.is_dead():
				continue
			if enemy.global_position.distance_to(other.global_position) <= aoe_radius:
				other.apply_freeze(freeze_duration)
	if remaining_pierce > 0:
		remaining_pierce -= 1
	else:
		dispose()


func _draw() -> void:
	var outer_color: Color = Color(0.2, 0.75, 1.0, 0.95)
	var inner_color: Color = Color(0.85, 0.98, 1.0, 0.95)
	draw_circle(Vector2.ZERO, 9.0, outer_color)
	draw_circle(Vector2.ZERO, 5.0, inner_color)
	draw_circle(Vector2.ZERO, 3.0, Color(1.0, 1.0, 1.0, 0.9))
