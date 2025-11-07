extends TowerBase
class_name FireMage

const PROJECTILE_SCRIPT_PATH := "res://scripts/projectiles/fire_projectile.gd"

var base_damage: float = 60.0
var projectile_speed: float = 300.0
var explosion_radius: float = 50.0
var splash_factor: float = 0.5
var projectile_id: String = "fireball"

func initialize(manager: GameManager, tower_data: Dictionary) -> void:
	super.initialize(manager, tower_data)
	base_damage = float(tower_data.get("base_damage", 60.0))
	projectile_speed = float(tower_data.get("projectile_speed", 300.0))
	explosion_radius = float(tower_data.get("explosion_radius", 50.0))
	splash_factor = float(tower_data.get("splash_factor", 0.5))
	projectile_id = tower_data.get("projectile_id", projectile_id)


func perform_attack() -> bool:
	var target: EnemyBase = get_nearest_enemy()
	if target == null:
		return false
	var projectile_script: Script = load(PROJECTILE_SCRIPT_PATH) as Script
	if projectile_script == null:
		return false
	var projectile: FireProjectile = projectile_script.new() as FireProjectile
	if projectile == null:
		return false
	var damage: float = base_damage * compute_damage_multiplier()
	projectile.initialize(game_manager, self, get_projectile_spawn_position(), target, projectile_speed, damage, explosion_radius, splash_factor)
	projectile.apply_visual_config(game_manager.get_projectile_config(projectile_id))
	game_manager.register_projectile(projectile)
	return true


func apply_upgrade(upgrade: Dictionary) -> void:
	var upgrade_type: String = str(upgrade.get("type", ""))
	match upgrade_type:
		"mul_damage":
			damage_bonus_stacks += 1
		"add_radius":
			explosion_radius += float(upgrade.get("value", 50.0))


func _draw() -> void:
	draw_rect(Rect2(Vector2(-9, -9), Vector2(18, 18)), Color(1.0, 0.4, 0.2))


func get_projectile_spawn_position() -> Vector2:
	return global_position + Vector2(8, 0)
