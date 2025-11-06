extends CanvasLayer
class_name UIRoot

var game_manager: GameManager

var wall_label: Label
var wave_label: Label
var status_label: Label
var upgrade_panel: Control
var option_buttons: Array[Button] = []
var result_label: Label

var current_choices: Array[Dictionary] = []

func initialize(_world_config: Dictionary) -> void:
	wall_label = $UI/TopPanel/InfoVBox/WallLabel
	wave_label = $UI/TopPanel/InfoVBox/WaveLabel
	status_label = $UI/TopPanel/InfoVBox/StatusLabel
	upgrade_panel = $UI/UpgradePanel
	result_label = $UI/ResultLabel
	if result_label:
		result_label.visible = false
	option_buttons = [
		$UI/UpgradePanel/UpgradeVBox/OptionContainer/OptionButton1,
		$UI/UpgradePanel/UpgradeVBox/OptionContainer/OptionButton2,
		$UI/UpgradePanel/UpgradeVBox/OptionContainer/OptionButton3
	]
	if upgrade_panel:
		upgrade_panel.visible = false
	for index in option_buttons.size():
		option_buttons[index].connect("pressed", Callable(self, "_on_option_pressed").bind(index))
	update_status("Preparing")
	var upgrade_system: UpgradeSystem = game_manager.upgrade_system
	if upgrade_system:
		upgrade_system.connect("upgrade_choices_ready", Callable(self, "_on_upgrade_choices_ready"))


func update_wall_hp(hp: int) -> void:
	if wall_label:
		wall_label.text = "Wall HP: %d" % hp


func update_wave(current_wave: int, total_waves: int) -> void:
	if wave_label:
		wave_label.text = "Wave %d / %d" % [current_wave, total_waves]
	update_status("Wave %d" % current_wave)


func update_status(text: String) -> void:
	if status_label:
		status_label.text = "Status: %s" % text


func show_upgrade_prompt() -> void:
	update_status("Upgrade available")
	if upgrade_panel:
		upgrade_panel.visible = true


func hide_upgrade_prompt() -> void:
	if upgrade_panel:
		upgrade_panel.visible = false
	update_status("Ready")


func show_victory() -> void:
	if result_label:
		result_label.visible = true
		result_label.text = "Victory!"
	update_status("Victory")


func show_defeat() -> void:
	if result_label:
		result_label.visible = true
		result_label.text = "Defeat!"
	update_status("Defeat")


func _on_upgrade_choices_ready(choices: Array) -> void:
	current_choices.clear()
	for choice in choices:
		if choice is Dictionary:
			current_choices.append(choice)
	if current_choices.is_empty():
		hide_upgrade_prompt()
		game_manager.resume_after_upgrade()
		return
	show_upgrade_prompt()
	for i in option_buttons.size():
		var button: Button = option_buttons[i]
		if i < current_choices.size():
			var choice: Dictionary = current_choices[i]
			var label: String = str(choice.get("id", "Upgrade"))
			var description: String = str(choice.get("description", ""))
			button.visible = true
			button.disabled = false
			button.text = "%s\n%s" % [label, description]
		else:
			button.visible = false


func _on_option_pressed(index: int) -> void:
	if index >= current_choices.size():
		return
	var choice: Dictionary = current_choices[index]
	var upgrade_id: String = str(choice.get("id", ""))
	for button in option_buttons:
		button.disabled = true
	if not upgrade_id.is_empty():
		game_manager.upgrade_system.choose_upgrade(upgrade_id)
