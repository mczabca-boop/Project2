extends TowerBase
class_name GeneralTower

const ARROW_SCRIPT_PATH := "res://scripts/projectiles/arrow.gd"

var base_damage: float = 40.0
var projectile_speed: float = 500.0
var pierce: int = 0
var multishot: int = 1
var projectile_id: String = "general_arrow"

func initialize(manager: GameManager, tower_data: Dictionary) -> void:
	super.initialize(manager, tower_data)
	base_damage = float(tower_data.get("base_damage", 40.0))
	projectile_speed = float(tower_data.get("projectile_speed", 500.0))
	pierce = int(tower_data.get("base_pierce", 0))
	multishot = int(tower_data.get("base_multishot", 1))
	projectile_id = tower_data.get("projectile_id", projectile_id)


func perform_attack() -> bool:
	var enemies: Array = game_manager.get_enemies()
	if enemies.is_empty():
		return false
	enemies.sort_custom(Callable(game_manager, "_sort_by_distance"))
	var shots: int = max(multishot, 1)
	for i in range(shots):
		var target: EnemyBase = enemies[i % enemies.size()]
		fire_arrow(target)
	return true


func fire_arrow(target: EnemyBase) -> void:
	if target == null:
		return
	var arrow_script: Script = load(ARROW_SCRIPT_PATH) as Script
	if arrow_script == null:
		return
	var arrow: ArrowProjectile = arrow_script.new() as ArrowProjectile
	if arrow == null:
		return
	var damage: float = base_damage * compute_damage_multiplier()
	arrow.initialize(game_manager, self, get_projectile_spawn_position(), target, projectile_speed, damage, pierce)
	arrow.apply_visual_config(game_manager.get_projectile_config(projectile_id))
	game_manager.register_projectile(arrow)


func apply_upgrade(upgrade: Dictionary) -> void:
	var upgrade_type: String = str(upgrade.get("type", ""))
	match upgrade_type:
		"add_pierce":
			pierce += int(upgrade.get("value", 1))
		"add_multishot":
			multishot += int(upgrade.get("value", 1))
			damage_penalty_stacks += 1
		"mul_damage":
			damage_bonus_stacks += 1


func _draw() -> void:
	draw_rect(Rect2(Vector2(-10, -10), Vector2(20, 20)), Color(0.8, 0.6, 0.3))
