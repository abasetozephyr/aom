class_name Minimap
extends Control

var main_ref: Node = null
var filter_mode: int = 0 # 0 default, 1 combat, 2 resource
var world_bounds: Rect2 = Rect2(-90, -90, 180, 180)

func _ready() -> void:
	custom_minimum_size = Vector2(168, 168)
	mouse_filter = MOUSE_FILTER_STOP

func _screen_to_world(p: Vector2) -> Vector2:
	var r := Vector2(clampf(p.x / maxf(size.x, 1.0), 0.0, 1.0), clampf(p.y / maxf(size.y, 1.0), 0.0, 1.0))
	return Vector2(
		world_bounds.position.x + r.x * world_bounds.size.x,
		world_bounds.position.y + r.y * world_bounds.size.y)

func _world_to_screen(w: Vector2) -> Vector2:
	var rx: float = (w.x - world_bounds.position.x) / maxf(world_bounds.size.x, 1.0)
	var ry: float = (w.y - world_bounds.position.y) / maxf(world_bounds.size.y, 1.0)
	return Vector2(rx * size.x, ry * size.y)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
			var w := _screen_to_world(mb.position)
			if main_ref and main_ref.has_method("minimap_jump"):
				main_ref.call("minimap_jump", w)
			accept_event()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.08, 0.14, 0.08))
	# Water strip approximation (right side band gets a blue tint if main has water)
	if main_ref:
		var water_x: float = float(main_ref.get("water_edge_x"))
		if water_x < 900.0:
			var wx: float = _world_to_screen(Vector2(water_x, 0)).x
			draw_rect(Rect2(wx, 0, size.x - wx, size.y), Color(0.15, 0.35, 0.65, 0.85))
	draw_rect(rect, Color(0.7, 0.65, 0.45), false, 2.0)
	if main_ref == null:
		return
	var units: Array = main_ref.get("units")
	var buildings: Array = main_ref.get("buildings")
	var palette: Array = main_ref.get("player_colors")
	for b in buildings:
		var be := b as Node3D
		if be == null:
			continue
		var bd: Dictionary = be.get("data")
		if bd.is_empty():
			continue
		var bid := str(be.get("building_id"))
		var cat := "resource"
		if bid in ["barracks", "archery", "stable", "siege_workshop", "tower", "fortress"]:
			cat = "combat"
		if filter_mode == 1 and cat != "combat":
			continue
		if filter_mode == 2 and cat != "resource":
			continue
		var p: int = int(be.get("player"))
		if p != 0 and not bool(main_ref.call("is_explored", be.global_position)):
			continue
		var sp := _world_to_screen(Vector2(be.global_position.x, be.global_position.z))
		var col: Color = palette[mini(p, palette.size() - 1)] if p < palette.size() else Color.WHITE
		draw_rect(Rect2(sp - Vector2(4, 4), Vector2(8, 8)), col)
	for u in units:
		var ue := u as Node3D
		if ue == null:
			continue
		var ud: Dictionary = ue.get("data")
		if ud.is_empty():
			continue
		var cat2: String = str(ud.get("cat", ""))
		if filter_mode == 1 and cat2 in ["civilian"]:
			continue
		if filter_mode == 2 and cat2 not in ["civilian"]:
			continue
		var p2: int = int(ue.get("player"))
		if p2 != 0 and not bool(main_ref.call("is_explored", ue.global_position)):
			continue
		var sp2 := _world_to_screen(Vector2(ue.global_position.x, ue.global_position.z))
		var col2: Color = palette[mini(p2, palette.size() - 1)] if p2 < palette.size() else Color.WHITE
		if bool(ue.get("is_dying")):
			continue
		draw_circle(sp2, 3.0, col2)
	# Flares
	var flares: Array = main_ref.get("flares")
	for f in flares:
		var fd: Dictionary = f
		var fp: Vector3 = fd.get("pos", Vector3.ZERO)
		var fs := _world_to_screen(Vector2(fp.x, fp.z))
		draw_line(fs + Vector2(-5, -5), fs + Vector2(5, 5), Color(1, 0.9, 0.2), 2.0)
		draw_line(fs + Vector2(-5, 5), fs + Vector2(5, -5), Color(1, 0.9, 0.2), 2.0)
	# Camera view diamond (approximate)
	var cam_pos: Vector3 = main_ref.get("cam_target")
	var cs := _world_to_screen(Vector2(cam_pos.x, cam_pos.z))
	var half: float = size.x * 0.30
	var diamond := PackedVector2Array([cs + Vector2(0, -half), cs + Vector2(half, 0), cs + Vector2(0, half), cs + Vector2(-half, 0)])
	draw_polyline(diamond, Color(1, 1, 1, 0.7), 1.5)
