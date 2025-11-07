extends TowerBase
class_name BoulderMage

func perform_attack() -> bool:
	return false


func _draw() -> void:
	draw_rect(Rect2(Vector2(-9, -9), Vector2(18, 18)), Color(0.6, 0.4, 0.2))
