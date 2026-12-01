extends Node

const REGISTRY = preload("res://mods-unpacked/Local-Starter/systems/auxiliary_gu_registry.gd")
const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const TEXTURES = "res://mods-unpacked/Local-Starter/content/textures/"
var _scene: Node
var sprites = {}
var scene_orbits = {}
var _poll = 0.0
var _time = 0.0

func _orbit_specs() -> Array:
	var specs = GU_CATALOG.get_orbit_specs().duplicate(true)
	var known = {}
	for spec in specs:
		known[str(spec.get("id", ""))] = true
	for entry in REGISTRY.ITEMS + REGISTRY.LIQUOR_ITEMS:
		if known.has(entry.id):
			continue
		var icon = entry.file + (".tres" if entry.has("rank") else "_icon.tres")
		specs.append({"id": entry.id, "orbit_icon": TEXTURES + icon, "orbit_phase": entry.phase, "orbit_scale": 0.48 if entry.has("rank") else 0.55, "lightning_wing": entry.id == "item_ri_lightning_wing_gu"})
	return specs

func _process(delta: float) -> void:
	var scene = get_tree().current_scene
	if scene != _scene:
		clear()
		_scene = scene
		_poll = 0.0
	if not scene is Main or get_tree().paused:
		return
	_time += delta
	_poll -= delta
	if _poll <= 0.0:
		_poll = 0.25
		for player in scene._players:
			if not is_instance_valid(player):
				continue
			for spec in _orbit_specs():
				_sync_orbit(player, spec)
	for entry in sprites.values():
		if not is_instance_valid(entry.sprite):
			continue
		var angle = _time * 1.5 + float(entry.phase)
		entry.sprite.position = Vector2(cos(angle) * 78.0, sin(angle) * 56.0 - 12.0)
		entry.sprite.rotation = sin(_time * 5.0 + entry.phase) * 0.12
		if entry.lightning_wing:
			var beat = sin(_time * 10.0 + entry.phase)
			entry.sprite.scale = Vector2(0.72 + 0.10 * beat, 0.72 - 0.08 * beat)
			entry.sprite.rotation = sin(_time * 5.0 + entry.phase) * 0.25

func _sync_orbit(player, spec: Dictionary) -> void:
	var id = str(spec.get("id", ""))
	var token = str(player.player_index) + ":" + id
	var owned = RunData.get_nb_item(Keys.generate_hash(id), player.player_index) > 0
	if spec.has("orbit_scene"):
		var holder = player._weapons_container if str(spec.get("orbit_holder", "")) == "weapons_container" else player
		if not is_instance_valid(holder):
			return
		var node_name = str(spec.get("orbit_node_name", ""))
		var existing = holder.get_node_or_null(node_name)
		if existing != null:
			scene_orbits[token] = existing
		if owned and existing == null:
			var packed = load(str(spec.orbit_scene))
			if packed != null:
				var node = packed.instance()
				if node != null:
					node.name = node_name
					holder.add_child(node)
					scene_orbits[token] = node
		elif not owned and existing != null:
			existing.queue_free()
			scene_orbits.erase(token)
		return
	if sprites.has(token) and (not is_instance_valid(sprites[token].sprite) or sprites[token].sprite.get_parent() != player):
		if is_instance_valid(sprites[token].sprite):
			sprites[token].sprite.queue_free()
		sprites.erase(token)
	if owned and not sprites.has(token):
		var texture = load(str(spec.get("orbit_icon", "")))
		if texture == null:
			return
		var sprite = Sprite.new()
		sprite.name = id + "_orbit"
		sprite.texture = texture
		var scale_value = float(spec.get("orbit_scale", 0.55))
		sprite.scale = Vector2(scale_value, scale_value)
		sprite.z_index = 1
		player.add_child(sprite)
		sprites[token] = {"sprite": sprite, "phase": float(spec.get("orbit_phase", 0.0)), "lightning_wing": bool(spec.get("lightning_wing", false))}
	elif not owned and sprites.has(token):
		sprites[token].sprite.queue_free()
		sprites.erase(token)

func clear() -> void:
	for entry in sprites.values():
		if is_instance_valid(entry.sprite):
			entry.sprite.queue_free()
	sprites.clear()
	for node in scene_orbits.values():
		if is_instance_valid(node):
			node.queue_free()
	scene_orbits.clear()

func _exit_tree() -> void:
	clear()
