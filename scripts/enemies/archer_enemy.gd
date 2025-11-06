extends EnemyBase
class_name ArcherEnemy

var attack_range: float = 200.0

func initialize(manager: GameManager, enemy_data: Dictionary, lane: int, start_distance: float, enemy_id: String) -> void:
	super.initialize(manager, enemy_data, lane, start_distance, enemy_id)
	attack_range = float(enemy_data.get("attack_range", 200.0))


func get_current_move_speed() -> float:
	if distance_to_wall <= attack_range:
		return 0.0
	return move_speed


func can_attack() -> bool:
	return distance_to_wall <= attack_range
