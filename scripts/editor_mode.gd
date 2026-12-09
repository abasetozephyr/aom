class_name EditorMode
extends RefCounted

# Scenario editor: place buildings, units and resources, override a unit's stats,
# save/load a map file and test-play it. Brushes are chosen in the editor panel.

var main_ref: Node = null
var active: bool = false
var brush_kind: String = "building" # building, unit, resource
var brush_id: String = "house"
var brush_player: int = 0
var rotation: float = 0.0
var stat_override: Dictionary = {}
var placing_trigger := false
var triggers: Array = []

func setup(m: Node) -> void:
	main_ref = m

func toggle(on: bool) -> void:
	active = on
	if main_ref and main_ref.has_method("on_editor_toggled"):
		main_ref.call("on_editor_toggled", on)

func set_brush(kind: String, id: String, player: int = 0) -> void:
	brush_kind = kind
	brush_id = id
	brush_player = player

func handle_click(pos: Vector3) -> void:
	if main_ref == null or not active:
		return
	match brush_kind:
		"building":
			var b: BuildingEntity = main_ref.call("spawn_building", brush_player, brush_id, pos, 1.0)
			if b and not stat_override.is_empty():
				b.max_hp = float(stat_override.get("hp", b.max_hp))
				b.hp = b.max_hp
		"unit":
			var u: UnitEntity = main_ref.call("spawn_unit", brush_player, brush_id, pos)
			if u and not stat_override.is_empty():
				u.max_hp = float(stat_override.get("hp", u.max_hp))
				u.hp = u.max_hp
				u.data["atk"] = float(stat_override.get("atk", u.data.get("atk", 5.0)))
		"resource":
			main_ref.call("editor_add_resource", brush_id, pos)
		"trigger":
			triggers.append({"pos": [pos.x, pos.y, pos.z], "text": "Objective complete"})
			main_ref.call("notify_player", "Trigger added: %d" % triggers.size())

func remove_at(pos: Vector3) -> void:
	if main_ref == null:
		return
	main_ref.call("editor_remove_at", pos)

func save_map(name: String) -> bool:
	if main_ref == null or not main_ref.has_method("editor_to_dict"):
		return false
	var data: Dictionary = main_ref.call("editor_to_dict")
	data["triggers"] = triggers
	var path := "user://maps/%s.json" % name.replace(" ", "_")
	if not DirAccess.dir_exists_absolute("user://maps"):
		DirAccess.make_dir_recursive_absolute("user://maps")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true

func load_map(name: String) -> bool:
	var path := "user://maps/%s.json" % name.replace(" ", "_")
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	if main_ref and main_ref.has_method("editor_load_dict"):
		main_ref.call("editor_load_dict", parsed)
		triggers = parsed.get("triggers", [])
		return true
	return false

func list_maps() -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute("user://maps"):
		return out
	var d := DirAccess.open("user://maps")
	if d == null:
		return out
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if not d.current_is_dir() and name.ends_with(".json"):
			out.append(name.substr(0, name.length() - 5))
		name = d.get_next()
	d.list_dir_end()
	return out
