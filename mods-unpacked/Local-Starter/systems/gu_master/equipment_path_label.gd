extends Reference

const CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const LOCALIZATION = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd")


static func for_item(item_id: String, description: String) -> String:
	return prepend(CATALOG.get_item_path(item_id), description)


static func prepend(path: String, description: String) -> String:
	if path == "":
		return description
	var english = LOCALIZATION.is_english()
	var label = "【%s%s】" % [LOCALIZATION.path_name(path, english), " Path" if english else ""]
	return label if description == "" else label + "\n" + description
