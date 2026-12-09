class_name SaveSystem
extends RefCounted

# JSON saves under user://saves. Every match (skirmish or campaign) can be saved
# by name; the campaign also autosaves after each scenario.

const DIR := "user://saves"

static func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		DirAccess.make_dir_recursive_absolute(DIR)

static func save_path(slot: String) -> String:
	var safe := ""
	for ch in slot:
		if ch.is_valid_identifier() or ch == "-" or ch == "_":
			safe += ch
		else:
			safe += "_"
	if safe == "":
		safe = "save"
	return "%s/%s.json" % [DIR, safe]

static func save_match(main_ref: Node, slot: String) -> bool:
	if main_ref == null or not main_ref.has_method("to_dict"):
		return false
	_ensure_dir()
	var data: Dictionary = main_ref.call("to_dict")
	var f := FileAccess.open(save_path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true

static func load_match(main_ref: Node, slot: String) -> bool:
	if main_ref == null or not main_ref.has_method("load_from_dict"):
		return false
	var path := save_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	main_ref.call("load_from_dict", parsed)
	return true

static func list_saves() -> Array:
	_ensure_dir()
	var out: Array = []
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if not d.current_is_dir() and name.ends_with(".json"):
			out.append(name.substr(0, name.length() - 5))
		name = d.get_next()
	d.list_dir_end()
	out.sort()
	return out

static func delete_save(slot: String) -> void:
	var path := save_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

static func autosave_campaign(main_ref: Node, campaign: String, mission: int) -> void:
	save_match(main_ref, "campaign_autosave")
	save_match(main_ref, "campaign_%s_%d" % [campaign.replace(" ", "_"), mission])

static func latest_autosave() -> String:
	if FileAccess.file_exists(save_path("campaign_autosave")):
		return "campaign_autosave"
	return ""
