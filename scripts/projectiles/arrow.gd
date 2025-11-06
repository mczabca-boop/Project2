extends ProjectileBase
class_name ArrowProjectile

func initialize(manager: GameManager, owner_ref: Node, start_position: Vector2, target: EnemyBase, projectile_speed: float, base_damage: float, pierce: int) -> void:
	var target_position: Vector2 = target.global_position if target else start_position + Vector2(0, -1)
	configure_base(manager, owner_ref, start_position, target_position, projectile_speed, base_damage, pierce)
	hit_radius = 10.0


func on_tick(_delta: float) -> void:
	for enemy in game_manager.get_enemies():
		if try_hit_enemy(enemy):
			if remaining_pierce < 0:
				break
	if global_position.y < -200 or global_position.y > game_manager.get_spawn_distance() + 200:
		dispose()


func _draw() -> void:
	draw_line(Vector2.ZERO, Vector2(0, -8), Color(0.9, 0.8, 0.5), 2.0)
