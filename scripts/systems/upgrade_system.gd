extends Node
class_name UpgradeSystem

signal upgrade_choices_ready(choices: Array)

var game_manager: GameManager
var upgrade_pool: Array[Dictionary] = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

func configure(pool: Array) -> void:
	upgrade_pool = pool.duplicate()
	rng.randomize()


func present_choices() -> void:
	if upgrade_pool.is_empty():
		emit_signal("upgrade_choices_ready", [])
		return
	var candidates: Array[Dictionary] = []
	for upgrade in upgrade_pool:
		if game_manager == null or game_manager.is_upgrade_available(upgrade):
			candidates.append(upgrade)
	if candidates.is_empty():
		emit_signal("upgrade_choices_ready", [])
		return
	var selection: Array[Dictionary] = []
	var count: int = min(3, candidates.size())
	for i in range(count):
		var index: int = rng.randi_range(0, candidates.size() - 1)
		selection.append(candidates[index])
		candidates.remove_at(index)
	emit_signal("upgrade_choices_ready", selection)


func choose_upgrade(upgrade_id: String) -> void:
	if game_manager:
		game_manager.apply_upgrade(upgrade_id)
