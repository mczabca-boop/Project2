extends TowerBase
class_name IceMage

const PROJECTILE_SCRIPT_PATH := "res://scripts/projectiles/ice_projectile.gd"

var base_damage: float = 50.0
var projectile_speed: float = 300.0
var pierce: int = 0
var freeze_duration: float = 1.0
var aoe_radius: float = 0.0
var projectile_id: String = "ice_shard"

func initialize(manager: GameManager, tower_data: Dictionary) -> void:
	super.initialize(manager, tower_data)
	base_damage = float(tower_data.get("base_damage", 50.0))
	projectile_speed = float(tower_data.get("projectile_speed", 300.0))
	pierce = int(tower_data.get("base_pierce", 0))
	freeze_duration = float(tower_data.get("freeze_duration", 1.0))
	aoe_radius = float(tower_data.get("base_aoe_radius", 0.0))
	projectile_id = tower_data.get("projectile_id", projectile_id)


func perform_attack() -> bool:
	var target: EnemyBase = get_nearest_enemy()
	if target == null:
		return false
	var projectile_script: Script = load(PROJECTILE_SCRIPT_PATH) as Script
	if projectile_script == null:
		return false
	var projectile: IceProjectile = projectile_script.new() as IceProjectile
	if projectile == null:
		return false
	var damage: float = base_damage * compute_damage_multiplier()
	projectile.initialize(game_manager, self, get_projectile_spawn_position(), target, projectile_speed, damage, pierce, freeze_duration, aoe_radius)
	projectile.apply_visual_config(game_manager.get_projectile_config(projectile_id))
	game_manager.register_projectile(projectile)
	return true


func apply_upgrade(upgrade: Dictionary) -> void:
	var upgrade_type: String = str(upgrade.get("type", ""))
	match upgrade_type:
		"add_pierce":
			pierce += int(upgrade.get("value", 1))
			damage_penalty_stacks += 1
		"aoe_freeze":
			aoe_radius += float(upgrade.get("radius", 50.0))


func _draw() -> void:
	draw_rect(Rect2(Vector2(-9, -9), Vector2(18, 18)), Color(0.4, 0.8, 1.0))


func get_projectile_spawn_position() -> Vector2:
	return global_position + Vector2(-8, 0)
