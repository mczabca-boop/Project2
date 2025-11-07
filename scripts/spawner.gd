extends Node
class_name Spawner

const ENEMY_SCRIPT_PATHS: Dictionary = {
	"melee": "res://scripts/enemies/melee_enemy.gd",
	"brute": "res://scripts/enemies/melee_enemy.gd",
	"boss": "res://scripts/enemies/melee_enemy.gd",
	"archer": "res://scripts/enemies/archer_enemy.gd"
}

const BOULDER_SCRIPT_PATH: String = "res://scripts/boulder.gd"

var game_manager: GameManager
var world_config: Dictionary = {}
var enemy_defs: Dictionary = {}

var spawn_schedule: Array[Dictionary] = []
var spawn_pointer: int = 0
var spawn_timer: float = 0.0
var wave_duration: float = 20.0
var wave_index: int = 0
var wave_finished: bool = true

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var lane_count: int = 10
var spawn_distance: float = 1000.0

var boulder_config: Dictionary = {}
var boulder_timer: float = 0.0
var boulder_count: int = 1
var boulder_damage_multiplier: float = 1.0
var boulder_damage_penalty_stacks: int = 0
var boulder_damage_bonus_stacks: int = 0
var boulder_enabled: bool = false

func configure(new_world_config: Dictionary, new_enemy_defs: Dictionary) -> void:
	world_config = new_world_config
	enemy_defs = new_enemy_defs
	lane_count = int(world_config.get("lane_count", 10))
	spawn_distance = float(world_config.get("spawn_distance", 1000.0))
	rng.randomize()


func configure_boulder(boulder_data: Dictionary) -> void:
	boulder_config = boulder_data
	boulder_count = int(boulder_data.get("base_count", 1))
	boulder_timer = 0.0
	boulder_damage_penalty_stacks = 0
	boulder_damage_bonus_stacks = 0
	boulder_enabled = false
	update_boulder_multiplier()


func start_wave(index: int, composition: Dictionary, duration: float) -> void:
	wave_index = index
	wave_duration = duration
	spawn_schedule.clear()
	spawn_pointer = 0
	spawn_timer = 0.0
	wave_finished = false

	var entries: Array[String] = []
	for enemy_type_value in composition.keys():
		var enemy_type: String = str(enemy_type_value)
		var count: int = int(composition.get(enemy_type_value, 0))
		for i in range(count):
			entries.append(enemy_type)

	if entries.is_empty():
		wave_finished = true
		return

	var interval: float = duration / float(entries.size())
	for idx in range(entries.size()):
		var entry: Dictionary = {}
		entry["type"] = entries[idx]
		entry["time"] = interval * idx
		spawn_schedule.append(entry)


func tick(delta: float) -> void:
	if not wave_finished:
		spawn_timer += delta
		while spawn_pointer < spawn_schedule.size():
			var entry: Dictionary = spawn_schedule[spawn_pointer]
			var scheduled_time: float = float(entry.get("time", 0.0))
			if scheduled_time > spawn_timer:
				break
			spawn_pointer += 1
			var enemy_type: String = str(entry.get("type", "melee"))
			queue_spawn(enemy_type)
		if spawn_pointer >= spawn_schedule.size():
			wave_finished = true

	handle_boulders(delta)


func queue_spawn(enemy_type: String) -> void:
	var enemy_script_path: String = str(ENEMY_SCRIPT_PATHS.get(enemy_type, ""))
	if enemy_script_path == "":
		return
	var enemy_script: Script = load(enemy_script_path) as Script
	if enemy_script == null:
		return
	var enemy_config: Dictionary = enemy_defs.get(enemy_type, {})
	if enemy_config.is_empty():
		return
	var lane: int = rng.randi_range(0, lane_count - 1)
	var enemy: EnemyBase = enemy_script.new() as EnemyBase
	if enemy == null:
		return
	enemy.initialize(game_manager, enemy_config, lane, spawn_distance, enemy_type)
	game_manager.register_enemy(enemy)


func cleanup_finished_spawns() -> void:
	# Nothing required currently; kept for API parity.
	pass


func handle_boulders(delta: float) -> void:
	if not boulder_enabled:
		return
	if boulder_config.is_empty() or game_manager == null or game_manager.state != GameManager.GameState.RUNNING:
		return
	boulder_timer += delta
	var interval: float = float(boulder_config.get("spawn_interval", 4.0))
	while boulder_timer >= interval:
		boulder_timer -= interval
		spawn_boulders()


func spawn_boulders() -> void:
	var count: int = int(max(boulder_count, 1))
	var chosen_lanes: Array[int] = _select_unique_lanes(count)
	for lane in chosen_lanes:
		var boulder_script: Script = load(BOULDER_SCRIPT_PATH) as Script
		if boulder_script == null:
			return
		var boulder: Boulder = boulder_script.new() as Boulder
		if boulder == null:
			continue
		boulder.initialize(game_manager, boulder_config, lane, boulder_damage_multiplier)
		game_manager.register_boulder(boulder)


func _select_unique_lanes(count: int) -> Array[int]:
	var result: Array[int] = []
	var available: Array[int] = []
	for lane_idx in range(lane_count):
		available.append(lane_idx)
	for _i in range(count):
		if available.is_empty():
			break
		var index: int = rng.randi_range(0, available.size() - 1)
		result.append(available[index])
		available.remove_at(index)
	return result


func apply_boulder_upgrade(upgrade: Dictionary) -> void:
	var upgrade_type: String = str(upgrade.get("type", ""))
	match upgrade_type:
		"mul_damage":
			boulder_damage_bonus_stacks += 1
		"add_count":
			boulder_count += int(upgrade.get("value", 1))
			boulder_damage_penalty_stacks += 1
	update_boulder_multiplier()


func update_boulder_multiplier() -> void:
	var base_damage: float = pow(0.8, boulder_damage_penalty_stacks)
	var boosted: float = pow(1.6, boulder_damage_bonus_stacks)
	boulder_damage_multiplier = base_damage * boosted


func enable_boulders() -> void:
	boulder_enabled = true
	boulder_timer = 0.0


func is_boulder_enabled() -> bool:
	return boulder_enabled
