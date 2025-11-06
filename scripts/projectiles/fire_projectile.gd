extends ProjectileBase
class_name FireProjectile

var explosion_radius: float = 50.0
var splash_factor: float = 0.5

func initialize(manager: GameManager, owner_ref: Node, start_position: Vector2, target: EnemyBase, projectile_speed: float, base_damage: float, radius: float, splash: float) -> void:
	var target_position: Vector2 = target.global_position if target else start_position + Vector2(0, -1)
	configure_base(manager, owner_ref, start_position, target_position, projectile_speed, base_damage, 0)
	explosion_radius = radius
	splash_factor = splash
	hit_radius = 14.0


func on_tick(_delta: float) -> void:
	for enemy in game_manager.get_enemies():
		if try_hit_enemy(enemy):
			break
	if global_position.y < -200 or global_position.y > game_manager.get_spawn_distance() + 200:
		dispose()


func on_hit(enemy: EnemyBase) -> void:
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
	draw_circle(Vector2.ZERO, 8.0, Color(1.0, 0.5, 0.2))
