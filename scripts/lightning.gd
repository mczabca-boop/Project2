extends Node2D
class_name LightningEffect

var start_position: Vector2 = Vector2.ZERO
var end_position: Vector2 = Vector2.ZERO
var lifetime: float = 0.15
var timer: float = 0.0

func initialize(start_point: Vector2, end_point: Vector2) -> void:
	start_position = start_point
	end_position = end_point
	timer = 0.0
	global_position = Vector2.ZERO
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	timer += delta
	if timer >= lifetime:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var color: Color = Color(0.9, 0.9, 1.0, 0.8 * (1.0 - timer / lifetime))
	var width: float = 3.0
	draw_line(start_position, end_position, color, width)
