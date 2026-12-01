extends Reference

const CONFIG_PATH = "user://ri_killer_move_hud.cfg"
const DEFAULT_POSITION = Vector2(16, 240)
const MARGIN = Vector2(8, 8)

static func available(viewport_size: Vector2, panel_size: Vector2) -> Vector2:
	return Vector2(max(0.0, viewport_size.x - panel_size.x - MARGIN.x * 2.0), max(0.0, viewport_size.y - panel_size.y - MARGIN.y * 2.0))

static func constrain(position: Vector2, viewport_size: Vector2, panel_size: Vector2) -> Vector2:
	var space = available(viewport_size, panel_size)
	return Vector2(clamp(position.x, MARGIN.x, MARGIN.x + space.x), clamp(position.y, MARGIN.y, MARGIN.y + space.y))

static func anchor_for(position: Vector2, viewport_size: Vector2, panel_size: Vector2) -> Vector2:
	var space = available(viewport_size, panel_size)
	var point = constrain(position, viewport_size, panel_size) - MARGIN
	return Vector2(point.x / space.x if space.x > 0 else 0.0, point.y / space.y if space.y > 0 else 0.0)

static func resolve(preference: Dictionary, viewport_size: Vector2, panel_size: Vector2) -> Vector2:
	if not preference.get("custom", false):
		return constrain(DEFAULT_POSITION, viewport_size, panel_size)
	var anchor = preference.get("anchor", Vector2.ZERO)
	var space = available(viewport_size, panel_size)
	return constrain(MARGIN + Vector2(space.x * anchor.x, space.y * anchor.y), viewport_size, panel_size)

static func load_preference() -> Dictionary:
	var fallback = {"custom": false, "anchor": Vector2.ZERO, "locked": false}
	var config = ConfigFile.new()
	if config.load(CONFIG_PATH) != OK or config.get_value("killer_move_bar", "version", 0) != 1:
		return fallback
	var anchor = config.get_value("killer_move_bar", "anchor", null)
	if not anchor is Vector2:
		return fallback
	# Reject non-finite numbers and tolerate ordinary out-of-bounds values.
	if anchor.x != anchor.x or anchor.y != anchor.y or abs(anchor.x) > 1000000 or abs(anchor.y) > 1000000:
		return fallback
	return {"custom": bool(config.get_value("killer_move_bar", "custom", false)), "anchor": Vector2(clamp(anchor.x, 0.0, 1.0), clamp(anchor.y, 0.0, 1.0)), "locked": bool(config.get_value("killer_move_bar", "locked", false))}

static func save_preference(preference: Dictionary) -> int:
	var config = ConfigFile.new()
	config.set_value("killer_move_bar", "version", 1)
	config.set_value("killer_move_bar", "custom", bool(preference.get("custom", false)))
	config.set_value("killer_move_bar", "anchor", preference.get("anchor", Vector2.ZERO))
	config.set_value("killer_move_bar", "locked", bool(preference.get("locked", false)))
	return config.save(CONFIG_PATH)
