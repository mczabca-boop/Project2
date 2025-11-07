extends ProjectileBase
class_name FireProjectile

var explosion_radius: float = 50.0
var splash_factor: float = 0.5

func initialize(manager: GameManager, owner_ref: Node, start_position: Vector2, target: EnemyBase, projectile_speed: float, base_damage: float, radius: float, splash: float) -> void:
	var target_position: Vector2 = target.global_position if target else start_position + Vector2(0, -1)
	configure_base(manager, owner_ref, start_position, target_position, projectile_speed, base_damage, 0)
	explosion_radius = radius
	splash_factor = splash
	modulate = Color(1.0, 0.65, 0.3, 1.0)
	hit_radius = 14.0


func on_tick(_delta: float) -> void:
	for enemy in game_manager.get_enemies():
		if try_hit_enemy(enemy):
			break
	if global_position.y < -200 or global_position.y > game_manager.get_spawn_distance() + 200:
		dispose()


func on_hit(enemy: EnemyBase) -> void:
	if game_manager:
		game_manager.spawn_explosion_effect(enemy.global_position, max(explosion_radius, 30.0), Color(1.0, 0.55, 0.2, 0.9))
	enemy.apply_damage(damage)
	if explosion_radius > 0.0:
		for other in game_manager.get_enemies():
			if other == enemy:
				continue
			if other == null or other.is_dead():
				continue
			if enemy.global_position.distance_to(other.global_position) <= explosion_radius:
				other.apply_damage(damage * splash_factor)
	dispose()


func _draw() -> void:
	var outer_color: Color = Color(1.0, 0.4, 0.1)
	var inner_color: Color = Color(1.0, 0.8, 0.4)
	draw_circle(Vector2.ZERO, 10.0, outer_color)
	draw_circle(Vector2.ZERO, 6.0, inner_color)
