extends Node2D
class_name ExplosionEffect

var radius: float = 50.0
var color: Color = Color(1, 0.6, 0.2, 0.9)
var lifetime: float = 0.4
var timer: float = 0.0

func initialize(position: Vector2, new_radius: float, new_color: Color) -> void:
	global_position = position
	radius = new_radius
	color = new_color
	timer = 0.0
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	timer += delta
	if timer >= lifetime:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var progress: float = clamp(timer / lifetime, 0.0, 1.0)
	var current_radius: float = lerp(radius * 0.3, radius, progress)
	var alpha: float = lerp(0.9, 0.0, progress)
	var draw_color: Color = Color(color.r, color.g, color.b, alpha)
	draw_circle(Vector2.ZERO, current_radius, draw_color)
	draw_circle(Vector2.ZERO, current_radius * 0.6, draw_color.darkened(0.2))
