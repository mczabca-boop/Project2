extends TowerBase
class_name LightningMage

const LIGHTNING_SCRIPT_PATH := "res://scripts/lightning.gd"

var base_damage: float = 80.0
var target_count: int = 1

func initialize(manager: GameManager, tower_data: Dictionary) -> void:
	super.initialize(manager, tower_data)
	base_damage = float(tower_data.get("base_damage", 80.0))
	target_count = int(tower_data.get("target_count", 1))


func perform_attack() -> bool:
	var enemies: Array = game_manager.get_nearest_enemies(target_count)
	if enemies.is_empty():
		return false
	var damage: float = base_damage * compute_damage_multiplier()
	for enemy in enemies:
		if enemy == null or enemy.is_dead():
			continue
		enemy.apply_damage(damage)
		_spawn_lightning_effect(enemy.global_position)
	return true


func _spawn_lightning_effect(target_position: Vector2) -> void:
	var lightning_script: Script = load(LIGHTNING_SCRIPT_PATH) as Script
	if lightning_script == null:
		return
	var lightning: LightningEffect = lightning_script.new() as LightningEffect
	if lightning == null:
		return
	lightning.initialize(global_position, target_position)
	game_manager.effect_container.add_child(lightning)


func apply_upgrade(upgrade: Dictionary) -> void:
	var upgrade_type: String = str(upgrade.get("type", ""))
	match upgrade_type:
		"add_target":
			target_count += int(upgrade.get("value", 1))
			damage_penalty_stacks += 1
		"mul_damage":
			damage_bonus_stacks += 1


func _draw() -> void:
	draw_rect(Rect2(Vector2(-9, -9), Vector2(18, 18)), Color(0.9, 0.9, 0.4))
