extends "res://mods-unpacked/Local-Starter/systems/fang_yuan_choice_ui.gd"

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().set_input_as_handled()
		_on_option_pressed("close")
