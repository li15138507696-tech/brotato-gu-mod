extends Reference

func tick(states: Array, delta: float) -> void:
	for state in states:
		if not state.sealed:
			state.remaining = max(0.0, float(state.remaining) - max(0.0, delta))

func start(state: Dictionary, recipe: Dictionary, cd_multiplier: float = 1.0) -> void:
	state.remaining = max(0.5, float(recipe.cooldown) * clamp(cd_multiplier, 0.35, 2.0))

func enter_wave(state: Dictionary, recipe: Dictionary) -> void:
	match recipe.get("wave_cooldown", "reset"):
		"reset": state.remaining = float(recipe.cooldown)
		"ready": state.remaining = 0.0
		"preserve": pass
