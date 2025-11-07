extends Node2D
class_name GameManager

const CONFIG_PATH := "res://data/config.json"

enum GameState { INIT, RUNNING, UPGRADING, VICTORY, DEFEAT }

@onready var spawner: Spawner = $Spawner
@onready var upgrade_system: UpgradeSystem = $UpgradeSystem
@onready var ui_root: UIRoot = $UIRoot
@onready var enemy_container: Node2D = $Enemies
@onready var projectile_container: Node2D = $Projectiles
@onready var effect_container: Node2D = $Effects
@onready var boulder_container: Node2D = $Boulders
@onready var tower_container: Node2D = $Towers

const TOWER_SCRIPTS := {
	"general": "res://scripts/towers/general_tower.gd",
	"mage_ice": "res://scripts/towers/ice_mage.gd",
	"mage_fire": "res://scripts/towers/fire_mage.gd",
	"mage_lightning": "res://scripts/towers/lightning_mage.gd",
	"boulder_mage": "res://scripts/towers/boulder_mage.gd"
}

var config: Dictionary = {}
var world_config: Dictionary = {}
var wave_config: Dictionary = {}
var enemy_defs: Dictionary = {}
var tower_defs: Dictionary = {}
var projectile_defs: Dictionary = {}
var boulder_def: Dictionary = {}
var upgrade_pool: Array[Dictionary] = []

var state: GameState = GameState.INIT
var current_wave: int = 0
var wave_elapsed: float = 0.0
var wall_hp: int = 0
var gameplay_paused: bool = false

var active_enemies: Array[EnemyBase] = []
var active_towers: Array[TowerBase] = []
var active_projectiles: Array[ProjectileBase] = []
var active_boulders: Array[Boulder] = []

var projectile_pool: Dictionary = {}
var lightning_pool: Array[LightningEffect] = []
var boulder_pool: Array[Boulder] = []

var lane_positions: Array[float] = []

var tower_stats: Dictionary = {}
var tower_unlocked: Dictionary = {
	"general": true,
	"mage_ice": false,
	"mage_fire": false,
	"mage_lightning": false,
	"boulder_mage": false
}
var general_lane_index: int = 0
var mage_lane_offsets: Array[int] = [1, -1, 2, -2, 3, -3, 4, -4, 5, -5]
var next_mage_lane_offset_index: int = 0

signal wall_hp_changed(current_hp: int)
signal wave_started(wave_index: int)
signal victory()
signal defeat()

func _ready() -> void:
	load_config()
	initialize_lanes()
	initialize_systems()
	initialize_towers()
	reset_wall()
	start_wave(1)
	queue_redraw()


func load_config() -> void:
	var file: FileAccess = FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if file == null:
		push_error("Failed to open config at %s" % CONFIG_PATH)
		return
	var text: String = file.get_as_text()
	file.close()
	var result: Variant = JSON.parse_string(text)
	if typeof(result) != TYPE_DICTIONARY:
		push_error("Config JSON is invalid.")
		return
	config = result
	world_config = config.get("world", {})
	wave_config = config.get("waves", {})
	enemy_defs = config.get("enemies", {})
	tower_defs = config.get("towers", {})
	projectile_defs = config.get("projectiles", {})
	boulder_def = tower_defs.get("boulder", {})
	upgrade_pool.clear()
	var upgrades_value: Variant = config.get("upgrades", [])
	if upgrades_value is Array:
		for item in upgrades_value:
			if item is Dictionary:
				upgrade_pool.append(item)
	var general_data: Dictionary = tower_defs.get("general", {})
	general_lane_index = int(general_data.get("position_lane", 0))
	next_mage_lane_offset_index = 0


func initialize_lanes() -> void:
	var lane_width: float = float(world_config.get("lane_width", 20.0))
	var lane_count: int = int(world_config.get("lane_count", 10))
	lane_positions.clear()
	for lane in lane_count:
		lane_positions.append(lane_width * 0.5 + lane * lane_width)


func initialize_systems() -> void:
	spawner.game_manager = self
	spawner.configure(world_config, enemy_defs)
	spawner.configure_boulder(tower_defs.get("boulder", {}))
	upgrade_system.game_manager = self
	upgrade_system.process_mode = Node.PROCESS_MODE_ALWAYS
	upgrade_system.configure(upgrade_pool)
	ui_root.game_manager = self
	ui_root.process_mode = Node.PROCESS_MODE_ALWAYS
	ui_root.initialize(world_config)


func initialize_towers() -> void:
	active_towers.clear()
	tower_stats.clear()
	tower_unlocked = {
		"general": true,
		"mage_ice": false,
		"mage_fire": false,
		"mage_lightning": false,
		"boulder_mage": false
	}
	next_mage_lane_offset_index = 0
	spawn_tower("general")


func reset_wall() -> void:
	wall_hp = world_config.get("wall_hp", 1000)
	emit_signal("wall_hp_changed", wall_hp)
	ui_root.update_wall_hp(wall_hp)


func get_lane_position(lane_index: int) -> float:
	return lane_positions[min(lane_index, lane_positions.size() - 1)]


func get_spawn_distance() -> float:
	return float(world_config.get("spawn_distance", 1000.0))


func get_lane_count() -> int:
	return lane_positions.size()


func get_lane_width() -> float:
	return float(world_config.get("lane_width", 20.0))


func get_projectile_config(projectile_id: String) -> Dictionary:
	return projectile_defs.get(projectile_id, {})


func start_wave(wave_index: int) -> void:
	current_wave = wave_index
	wave_elapsed = 0.0
	state = GameState.RUNNING
	gameplay_paused = false
	ui_root.hide_upgrade_prompt()
	var composition: Dictionary = compute_wave_composition(wave_index)
	spawner.start_wave(wave_index, composition, world_config.get("wave_interval", 20.0))
	ui_root.update_wave(wave_index, world_config.get("total_waves", 10))
	emit_signal("wave_started", wave_index)


func compute_wave_composition(wave_index: int) -> Dictionary:
	var base_count: int = int(wave_config.get("base_enemy_count", 20))
	var increment: int = int(wave_config.get("enemy_increment_per_wave", 5))
	var total: int = base_count + increment * (wave_index - 1)
	var composition: Dictionary = {
		"melee": 0,
		"archer": 0,
		"brute": 0,
		"boss": 0
	}

	if wave_index == wave_config.get("boss_wave", 10):
		var boss_count: int = int(wave_config.get("boss_count", 1))
		composition["boss"] = boss_count
		total -= boss_count

	if wave_index >= wave_config.get("archer_ratio_from_wave", 2):
		var archer_ratio: float = float(wave_config.get("archer_ratio", 0.2))
		var archers: int = int(floor(total * archer_ratio))
		composition["archer"] = archers
		total -= archers

	if wave_index >= wave_config.get("brute_ratio_from_wave", 3):
		var brute_ratio: float = float(wave_config.get("brute_ratio", 0.1))
		var brutes: int = int(floor(total * brute_ratio))
		composition["brute"] = brutes
		total -= brutes

	if total > 0:
		composition["melee"] = total

	return composition


func register_enemy(enemy: EnemyBase) -> void:
	active_enemies.append(enemy)
	enemy_container.add_child(enemy)
	enemy.connect("enemy_died", Callable(self, "_on_enemy_died"))
	enemy.connect("enemy_reached_wall", Callable(self, "_on_enemy_reached_wall"))


func _on_enemy_died(enemy: EnemyBase) -> void:
	active_enemies.erase(enemy)
	if enemy.get_parent() == enemy_container:
		enemy.queue_free()
	if active_enemies.is_empty() and state == GameState.RUNNING and spawner.wave_finished and current_wave >= world_config.get("total_waves", 10):
		check_victory_condition()


func _on_enemy_reached_wall(_enemy: EnemyBase) -> void:
	# Enemy reached wall this frame; GameManager handles attacks in tick order.
	pass


func spawn_projectile(projectile_scene: PackedScene) -> ProjectileBase:
	var node: Node = projectile_scene.instantiate()
	var projectile: ProjectileBase = node as ProjectileBase
	if projectile == null:
		if node:
			node.queue_free()
		return null
	projectile_container.add_child(projectile)
	active_projectiles.append(projectile)
	return projectile


func register_projectile(projectile: ProjectileBase) -> void:
	if projectile not in active_projectiles:
		active_projectiles.append(projectile)
	projectile_container.add_child(projectile)


func unregister_projectile(projectile: ProjectileBase) -> void:
	active_projectiles.erase(projectile)
	if is_instance_valid(projectile):
		projectile.queue_free()


func register_boulder(boulder: Boulder) -> void:
	if boulder not in active_boulders:
		active_boulders.append(boulder)
	boulder_container.add_child(boulder)


func unregister_boulder(boulder: Boulder) -> void:
	active_boulders.erase(boulder)
	if is_instance_valid(boulder):
		boulder.queue_free()


func spawn_tower(category: String) -> void:
	if tower_stats.has(category):
		return
	var tower_data_raw: Dictionary = tower_defs.get(category, {})
	if tower_data_raw.is_empty():
		return
	var tower_data: Dictionary = tower_data_raw.duplicate()
	if category != "general":
		tower_data["position_lane"] = get_next_mage_lane()
	var script_path: String = str(TOWER_SCRIPTS.get(category, ""))
	if script_path == "":
		return
	var tower_script: Script = load(script_path) as Script
	if tower_script == null:
		return
	var tower: TowerBase = tower_script.new() as TowerBase
	if tower == null:
		return
	tower.initialize(self, tower_data)
	tower_container.add_child(tower)
	active_towers.append(tower)
	tower_stats[category] = tower
	tower_unlocked[category] = true


func unlock_tower(category: String) -> void:
	if tower_unlocked.get(category, false):
		return
	spawn_tower(category)


func unlock_boulders() -> void:
	if spawner.is_boulder_enabled():
		return
	spawn_tower("boulder_mage")
	spawner.enable_boulders()


func get_next_mage_lane() -> int:
	var lane: int = general_lane_index
	if mage_lane_offsets.is_empty():
		return clamp(lane, 0, get_lane_count() - 1)
	var offset_index: int = next_mage_lane_offset_index % mage_lane_offsets.size()
	var offset: int = mage_lane_offsets[offset_index]
	next_mage_lane_offset_index += 1
	lane += offset
	return clamp(lane, 0, get_lane_count() - 1)


func spawn_explosion_effect(position: Vector2, radius: float, color: Color) -> void:
	var explosion: ExplosionEffect = ExplosionEffect.new()
	explosion.initialize(position, radius, color)
	effect_container.add_child(explosion)


func notify_wall_damage(amount: int) -> void:
	wall_hp = max(wall_hp - amount, 0)
	ui_root.update_wall_hp(wall_hp)
	emit_signal("wall_hp_changed", wall_hp)
	if wall_hp <= 0:
		state = GameState.DEFEAT
		gameplay_paused = true
		ui_root.show_defeat()
		emit_signal("defeat")


func notify_enemy_cleared(enemy: EnemyBase) -> void:
	active_enemies.erase(enemy)
	if active_enemies.is_empty():
		check_victory_condition()


func check_victory_condition() -> void:
	if current_wave >= world_config.get("total_waves", 10) and active_enemies.is_empty() and spawner.wave_finished:
		state = GameState.VICTORY
		gameplay_paused = true
		ui_root.show_victory()
		emit_signal("victory")


func enter_upgrade_phase() -> void:
	if state != GameState.RUNNING:
		return
	gameplay_paused = true
	state = GameState.UPGRADING
	upgrade_system.present_choices()
	ui_root.show_upgrade_prompt()


func apply_upgrade(upgrade_id: String) -> void:
	for upgrade in upgrade_pool:
		if upgrade.get("id", "") == upgrade_id:
			var category: String = str(upgrade.get("category", ""))
			var upgrade_type: String = str(upgrade.get("type", ""))
			if category == "boulder":
				if upgrade_type == "summon":
					unlock_boulders()
				else:
					spawner.apply_boulder_upgrade(upgrade)
			else:
				if upgrade_type == "summon":
					unlock_tower(category)
				else:
					var tower: TowerBase = tower_stats.get(category)
					if tower:
						tower.apply_upgrade(upgrade)
			break
	ui_root.hide_upgrade_prompt()
	resume_after_upgrade()


func resume_after_upgrade() -> void:
	if state != GameState.UPGRADING:
		return
	gameplay_paused = false
	state = GameState.RUNNING
	if current_wave < world_config.get("total_waves", 10):
		start_wave(current_wave + 1)
	else:
		check_victory_condition()


func _physics_process(delta: float) -> void:
	if gameplay_paused or state not in [GameState.RUNNING]:
		return

	wave_elapsed += delta
	spawner.tick(delta)

	for tower in active_towers:
		tower.tick(delta)

	for projectile in active_projectiles.duplicate():
		if is_instance_valid(projectile):
			projectile.tick(delta)

	for boulder in active_boulders.duplicate():
		if is_instance_valid(boulder):
			boulder.tick(delta)

	for enemy in active_enemies.duplicate():
		if is_instance_valid(enemy):
			enemy.pre_attack_tick(delta)

	remove_dead_enemies()

	var total_wall_damage: int = 0
	for enemy in active_enemies.duplicate():
		if is_instance_valid(enemy):
			total_wall_damage += enemy.resolve_attack()
	if total_wall_damage > 0:
		notify_wall_damage(total_wall_damage)

	if wave_elapsed >= world_config.get("wave_interval", 20.0) and current_wave < world_config.get("total_waves", 10) and not spawner.wave_finished:
		# Allow spawner to continue until queue is empty
		pass

	if wave_elapsed >= world_config.get("wave_interval", 20.0) and current_wave < world_config.get("total_waves", 10) and spawner.wave_finished and state == GameState.RUNNING:
		enter_upgrade_phase()

	if state == GameState.RUNNING and current_wave >= world_config.get("total_waves", 10) and spawner.wave_finished and active_enemies.is_empty():
		check_victory_condition()


func remove_dead_enemies() -> void:
	for enemy in active_enemies.duplicate():
		if not is_instance_valid(enemy):
			active_enemies.erase(enemy)
			continue
		if enemy.is_dead():
			active_enemies.erase(enemy)
			enemy.queue_free()
	spawner.cleanup_finished_spawns()


func get_enemies() -> Array:
	return active_enemies


func get_nearest_enemies(count: int) -> Array:
	var sorted: Array[EnemyBase] = active_enemies.duplicate()
	sorted.sort_custom(Callable(self, "_sort_by_distance"))
	var limit: int = min(count, sorted.size())
	var result: Array[EnemyBase] = []
	for i in range(limit):
		result.append(sorted[i])
	return result


func _sort_by_distance(a: EnemyBase, b: EnemyBase) -> bool:
	if a.distance_to_wall == b.distance_to_wall:
		return a.get_instance_id() < b.get_instance_id()
	return a.distance_to_wall < b.distance_to_wall


func _draw() -> void:
	var lane_width: float = float(world_config.get("lane_width", 20.0))
	var lane_count: int = int(world_config.get("lane_count", 10))
	var spawn_distance: float = float(world_config.get("spawn_distance", 1000.0))
	var total_width: float = lane_width * lane_count
	var grid_color: Color = Color(0.2, 0.2, 0.2, 0.4)
	for i in range(lane_count + 1):
		var x: float = i * lane_width
		draw_line(Vector2(x, 0), Vector2(x, spawn_distance), grid_color, 1.0)
	draw_rect(Rect2(Vector2(0, spawn_distance), Vector2(total_width, 30.0)), Color(0.4, 0.25, 0.15, 1.0), true)


func is_upgrade_available(upgrade: Dictionary) -> bool:
	var category: String = str(upgrade.get("category", ""))
	var upgrade_type: String = str(upgrade.get("type", ""))

	if category == "boulder":
		var boulder_enabled: bool = spawner.is_boulder_enabled()
		if not boulder_enabled:
			return upgrade_type == "summon"
		return upgrade_type != "summon"

	if not tower_unlocked.has(category):
		return true

	var unlocked: bool = tower_unlocked.get(category, false)
	if not unlocked:
		return upgrade_type == "summon"
	return upgrade_type != "summon"
