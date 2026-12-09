class_name HUD
extends Control

# All interface in one Control: resource bar, age/god-power bar, minimap with
# filters, command panel with training/research/build buttons and production
# queue, objectives, banners, chat/cheat line, and the menu/help/score windows.

var main_ref: Node = null
var minimap: Minimap = null

var res_labels: Dictionary = {}
var pop_label: Label = null
var age_label: Label = null
var power_bar: HBoxContainer = null
var cmd_box: VBoxContainer = null
var queue_row: HBoxContainer = null
var info_label: Label = null
var banner_label: Label = null
var banner_timer: float = 0.0
var notif_box: VBoxContainer = null
var objectives_box: VBoxContainer = null
var chat_edit: LineEdit = null
var chat_flag: bool = false
var placement_label: Label = null
var pause_label: Label = null

var menu_panel: PanelContainer = null
var help_panel: PanelContainer = null
var improvements_panel: PanelContainer = null
var score_panel: PanelContainer = null
var civ_panel: PanelContainer = null
var status_panel: PanelContainer = null
var tribute_panel: PanelContainer = null
var god_panel: PanelContainer = null
var editor_panel: PanelContainer = null
var postgame_panel: PanelContainer = null
var save_panel: PanelContainer = null
var cine_panel: PanelContainer = null
var cine_label: Label = null
var cine_lines: Array = []
var cine_index: int = 0
var cine_timer: float = 0.0
var blocking: Array = []
var sel_sig: String = ""
var menu_open: bool = false

const PANEL_COL := Color(0.09, 0.1, 0.09, 0.92)
const TEXT_COL := Color(0.93, 0.9, 0.82)
const GOLD := Color(0.96, 0.83, 0.45)

func setup(m: Node) -> void:
	main_ref = m
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_top_bar()
	_build_menu_buttons()
	_build_power_bar()
	_build_minimap()
	_build_command_panel()
	_build_banners()
	_build_chat()
	_build_windows()
	set_process(true)

# --- construction helpers -------------------------------------------------

func _style(p: PanelContainer) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_COL
	sb.set_corner_radius_all(4)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.35, 0.3, 0.2, 0.9)
	p.add_theme_stylebox_override("panel", sb)

func _panel(preset: int, l: float, t: float, r: float, b: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(preset)
	p.offset_left = l
	p.offset_top = t
	p.offset_right = r
	p.offset_bottom = b
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	_style(p)
	add_child(p)
	blocking.append(p)
	return p

func _label(text: String, size: int = 13, col: Color = TEXT_COL) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.add_theme_font_size_override("font_size", size)
	lab.add_theme_color_override("font_color", col)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lab

func _button(text: String, cb: Callable, size: int = 12) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(cb)
	return b

func _clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

func _build_top_bar() -> void:
	var p := _panel(Control.PRESET_TOP_WIDE, 0.0, 0.0, 0.0, 32.0)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	p.add_child(hb)
	for key in ["food", "wood", "gold", "favor"]:
		var lab := _label("%s: 0" % key.capitalize(), 13, GOLD)
		res_labels[key] = lab
		hb.add_child(lab)
	pop_label = _label("Pop: 0/0")
	hb.add_child(pop_label)
	age_label = _label("Archaic Age")
	hb.add_child(age_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(spacer)
	hb.add_child(_label("AOM", 13, Color(0.8, 0.7, 0.4)))

func _build_menu_buttons() -> void:
	var p := _panel(Control.PRESET_TOP_RIGHT, -560.0, 34.0, -4.0, 62.0)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	p.add_child(hb)
	hb.add_child(_button("Civ", Callable(self, "toggle_civ_chart"), 11))
	hb.add_child(_button("Status", Callable(self, "toggle_status"), 11))
	hb.add_child(_button("Tribute", Callable(self, "toggle_tribute"), 11))
	hb.add_child(_button("Chat", Callable(self, "chat_open"), 11))
	hb.add_child(_button("Help", Callable(self, "toggle_help"), 11))
	hb.add_child(_button("Menu", Callable(self, "toggle_menu"), 11))

func _build_power_bar() -> void:
	var p := _panel(Control.PRESET_CENTER_TOP, -260.0, 34.0, 260.0, 70.0)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	p.add_child(hb)
	hb.add_child(_label("Powers:", 12))
	power_bar = HBoxContainer.new()
	power_bar.add_theme_constant_override("separation", 4)
	hb.add_child(power_bar)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(spacer)
	hb.add_child(_button("Advance Age", Callable(self, "_on_advance_age"), 11))

func _build_minimap() -> void:
	var p := _panel(Control.PRESET_BOTTOM_LEFT, 6.0, -206.0, 190.0, -6.0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	p.add_child(vb)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(176.0, 158.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(holder)
	minimap = Minimap.new()
	minimap.set_anchors_preset(Control.PRESET_FULL_RECT)
	minimap.custom_minimum_size = Vector2(176.0, 158.0)
	holder.add_child(minimap)
	minimap.main_ref = main_ref
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	vb.add_child(row)
	row.add_child(_button("All", Callable(self, "_on_filter").bind(0), 10))
	row.add_child(_button("Cbt", Callable(self, "_on_filter").bind(1), 10))
	row.add_child(_button("Res", Callable(self, "_on_filter").bind(2), 10))
	row.add_child(_button("Flare", Callable(self, "_on_flare"), 10))
	row.add_child(_button("Idle", Callable(self, "_on_idle"), 10))

func _build_command_panel() -> void:
	var p := _panel(Control.PRESET_BOTTOM_WIDE, 196.0, -206.0, -6.0, -6.0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	p.add_child(vb)
	info_label = _label("No selection", 12)
	vb.add_child(info_label)
	queue_row = HBoxContainer.new()
	queue_row.add_theme_constant_override("separation", 3)
	vb.add_child(queue_row)
	cmd_box = VBoxContainer.new()
	cmd_box.add_theme_constant_override("separation", 3)
	vb.add_child(cmd_box)
	placement_label = _label("", 12, GOLD)
	vb.add_child(placement_label)

func _build_banners() -> void:
	banner_label = _label("", 22, GOLD)
	banner_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner_label.offset_left = -300.0
	banner_label.offset_right = 300.0
	banner_label.offset_top = 80.0
	banner_label.offset_bottom = 120.0
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.visible = false
	add_child(banner_label)
	var op := _panel(Control.PRESET_TOP_LEFT, 6.0, 70.0, 266.0, 190.0)
	var ov := VBoxContainer.new()
	op.add_child(ov)
	ov.add_child(_label("Objectives", 13, GOLD))
	objectives_box = VBoxContainer.new()
	ov.add_child(objectives_box)
	notif_box = VBoxContainer.new()
	notif_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	notif_box.offset_left = 8.0
	notif_box.offset_right = 420.0
	notif_box.offset_top = -320.0
	notif_box.offset_bottom = -212.0
	notif_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(notif_box)
	pause_label = _label("PAUSED", 26, GOLD)
	pause_label.set_anchors_preset(Control.PRESET_CENTER)
	pause_label.offset_left = -80.0
	pause_label.offset_right = 80.0
	pause_label.offset_top = -18.0
	pause_label.offset_bottom = 18.0
	pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_label.visible = false
	add_child(pause_label)

func _build_chat() -> void:
	chat_edit = LineEdit.new()
	chat_edit.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	chat_edit.offset_left = -300.0
	chat_edit.offset_right = 300.0
	chat_edit.offset_top = -260.0
	chat_edit.offset_bottom = -228.0
	chat_edit.placeholder_text = "Enter a cheat code or command, then press Enter"
	chat_edit.visible = false
	chat_edit.text_submitted.connect(Callable(self, "_on_chat_submit"))
	chat_edit.gui_input.connect(Callable(self, "_on_chat_input"))
	add_child(chat_edit)

func _build_windows() -> void:
	menu_panel = _window_panel("Menu", 340.0, 420.0)
	var mv: VBoxContainer = menu_panel.get_child(0).get_child(0)
	mv.add_child(_button("New Skirmish", Callable(self, "_on_new_skirmish")))
	mv.add_child(_button("Campaigns", Callable(self, "_on_campaigns")))
	mv.add_child(_button("Save Game", Callable(self, "open_save_dialog")))
	mv.add_child(_button("Load Game", Callable(self, "open_load_dialog")))
	mv.add_child(_button("Scenario Editor", Callable(self, "_on_editor_toggle")))
	mv.add_child(_button("Restart Match", Callable(self, "restart_match")))
	mv.add_child(_button("Resign", Callable(self, "resign")))
	var speed_row := HBoxContainer.new()
	speed_row.add_child(_button("0.5x", Callable(self, "_on_speed").bind(0.5)))
	speed_row.add_child(_button("1x", Callable(self, "_on_speed").bind(1.0)))
	speed_row.add_child(_button("2x", Callable(self, "_on_speed").bind(2.0)))
	speed_row.add_child(_button("3x", Callable(self, "_on_speed").bind(3.0)))
	mv.add_child(speed_row)
	mv.add_child(_button("Pause / Resume", Callable(self, "_on_pause")))
	mv.add_child(_button("Close", Callable(self, "toggle_menu")))
	help_panel = _window_panel("Help", 520.0, 460.0)
	improvements_panel = _window_panel("Improvements — F2", 520.0, 460.0)
	score_panel = _window_panel("Score — F4", 460.0, 400.0)
	civ_panel = _window_panel("Civilization — F5", 520.0, 400.0)
	status_panel = _window_panel("Player Status — F3", 460.0, 400.0)
	tribute_panel = _window_panel("Tribute", 420.0, 360.0)
	god_panel = _window_panel("Choose a God", 520.0, 300.0)
	editor_panel = _window_panel("Scenario Editor", 380.0, 520.0)
	postgame_panel = _window_panel("Results", 520.0, 520.0)
	save_panel = _window_panel("Save / Load", 420.0, 420.0)
	cine_panel = _window_panel("", 700.0, 130.0)
	var cvb: VBoxContainer = cine_panel.get_child(0).get_child(0)
	cine_label = _label("", 15)
	cine_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cvb.add_child(cine_label)
	cine_panel.visible = false
	_set_closed()

func _window_panel(title: String, w: float, h: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -w * 0.5
	p.offset_right = w * 0.5
	p.offset_top = -h * 0.5
	p.offset_bottom = h * 0.5
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	_style(p)
	p.add_theme_stylebox_override("panel", _dark_style())
	add_child(p)
	blocking.append(p)
	var sc := ScrollContainer.new()
	p.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	sc.add_child(vb)
	vb.add_child(_label(title, 16, GOLD))
	return p

func _dark_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.07, 0.97)
	sb.set_corner_radius_all(6)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.45, 0.38, 0.22)
	return sb

# --- state helpers -------------------------------------------------------

func _set_closed() -> void:
	for p in [menu_panel, help_panel, improvements_panel, score_panel, civ_panel,
			status_panel, tribute_panel, god_panel, editor_panel, postgame_panel, save_panel]:
		if p:
			p.visible = false

func toggle_menu() -> void:
	var was := menu_panel.visible if menu_panel else false
	_set_closed()
	if menu_panel:
		menu_panel.visible = not was
	menu_open = menu_panel.visible if menu_panel else false

func toggle_help() -> void:
	var was := help_panel.visible if help_panel else false
	_set_closed()
	if help_panel:
		help_panel.visible = not was
		if help_panel.visible:
			_fill_help()

func toggle_improvements() -> void:
	var was := improvements_panel.visible if improvements_panel else false
	_set_closed()
	if improvements_panel:
		improvements_panel.visible = not was
		if improvements_panel.visible:
			_fill_list(improvements_panel, main_ref.call("improvements_data"), "Improvements — F2")

func toggle_score() -> void:
	var was := score_panel.visible if score_panel else false
	_set_closed()
	if score_panel:
		score_panel.visible = not was
		if score_panel.visible:
			_fill_list(score_panel, _score_lines(), "Score — F4")

func toggle_civ_chart() -> void:
	var was := civ_panel.visible if civ_panel else false
	_set_closed()
	if civ_panel:
		civ_panel.visible = not was
		if civ_panel.visible:
			_fill_list(civ_panel, main_ref.call("civ_chart_data"), "Civilization — F5")

func toggle_status() -> void:
	var was := status_panel.visible if status_panel else false
	_set_closed()
	if status_panel:
		status_panel.visible = not was
		if status_panel.visible:
			_fill_list(status_panel, _score_lines(), "Player Status — F3")

func toggle_tribute() -> void:
	var was := tribute_panel.visible if tribute_panel else false
	_set_closed()
	if tribute_panel:
		tribute_panel.visible = not was
		if tribute_panel.visible:
			_fill_tribute()

func _fill_list(p: PanelContainer, lines: Array, title: String) -> void:
	var vb: VBoxContainer = p.get_child(0).get_child(0)
	_clear(vb)
	vb.add_child(_label(title, 16, GOLD))
	for i in range(lines.size()):
		var text := str(lines[i])
		if text.begins_with("{"):
			continue
		vb.add_child(_label(text, 12))
	vb.add_child(_button("Close", Callable(self, "_close_all")))

func _fill_help() -> void:
	var vb: VBoxContainer = help_panel.get_child(0).get_child(0)
	_clear(vb)
	vb.add_child(_label("Help — F1", 16, GOLD))
	var lines := [
		"Camera: WASD or screen edges, wheel to zoom, Q/E to rotate.",
		"Selection: left click, drag a box, double click selects all of a type, shift adds.",
		"Commands: right click to move, gather, build, repair or attack.",
		"Villagers collect food, wood and gold; drop them at the Town Center or a camp.",
		"Advance ages at the Town Center; each age lets you worship a new god.",
		"God powers are used once from the power bar, then click the target.",
		"Hotkeys: F1 help, F2 improvements, F3 status, F4 score, F5 civilization,",
		"F8 quicksave, F9 quickload, P pause, Period idle villager, Delete delete.",
		"Press Enter and type a cheat code, then Enter again.",
	]
	for l in lines:
		vb.add_child(_label(str(l), 12))
	vb.add_child(_label("Unit roster", 14, GOLD))
	for k in GameData.units().keys():
		var d: Dictionary = GameData.units()[k]
		vb.add_child(_label("%s — %s, HP %d, attack %d" % [str(d.get("name", k)), str(d.get("cat", "")), int(float(d.get("hp", 0))), int(float(d.get("atk", 0)))], 11))
	vb.add_child(_button("Close", Callable(self, "_close_all")))

func _score_lines() -> Array:
	var out: Array = []
	for row in main_ref.call("score_data"):
		var r: Dictionary = row
		out.append("%s — score %d, pop %s, %s%s" % [
			str(r.get("name", "")), int(r.get("score", 0)), str(r.get("pop", "")),
			str(r.get("age", "")), "" if bool(r.get("alive", true)) else " (defeated)"])
	return out

func _fill_tribute() -> void:
	var vb: VBoxContainer = tribute_panel.get_child(0).get_child(0)
	_clear(vb)
	vb.add_child(_label("Tribute", 16, GOLD))
	var players: Array = main_ref.get("players")
	for i in range(1, players.size()):
		var row := HBoxContainer.new()
		row.add_child(_label(str((players[i] as Dictionary).get("name", "Player %d" % i)), 12))
		for kind in ["food", "wood", "gold"]:
			row.add_child(_button("+100 %s" % kind, Callable(self, "_on_tribute").bind(i, str(kind), 100.0), 10))
		vb.add_child(row)
	vb.add_child(_button("Close", Callable(self, "_close_all")))

func _close_all() -> void:
	_set_closed()
	menu_open = false

# --- chat ----------------------------------------------------------------

func chat_open() -> void:
	chat_edit.visible = true
	chat_flag = true
	chat_edit.text = ""
	chat_edit.grab_focus()

func is_chat_open() -> bool:
	return chat_flag

func is_mouse_over_ui() -> bool:
	if menu_open:
		return true
	var mp := get_viewport().get_mouse_position()
	for c in blocking:
		var ctl := c as Control
		if ctl == null or not ctl.visible:
			continue
		if ctl.get_global_rect().has_point(mp):
			return true
	return false

func _on_chat_submit(text: String) -> void:
	chat_flag = false
	chat_edit.visible = false
	main_ref.call("submit_chat", text)

func _on_chat_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		chat_flag = false
		chat_edit.visible = false

# --- callbacks -----------------------------------------------------------

func _on_filter(mode: int) -> void:
	if minimap:
		minimap.filter_mode = mode

func _on_flare() -> void:
	main_ref.call("minimap_flare", main_ref.get("cam_target"))

func _on_idle() -> void:
	main_ref.call("cycle_idle_villager")

func _on_train(unit_id: String) -> void:
	var bs: Array = main_ref.call("selected_buildings")
	if bs.size() > 0:
		main_ref.call("queue_train", bs[0], unit_id)

func _on_research(tech_id: String) -> void:
	var bs: Array = main_ref.call("selected_buildings")
	if bs.size() > 0:
		main_ref.call("research_tech", bs[0], tech_id)

func _on_cancel(b: BuildingEntity, idx: int) -> void:
	main_ref.call("cancel_queue", b, idx)

func _on_place(bid: String) -> void:
	main_ref.call("begin_placement", bid)

func _on_advance_age() -> void:
	main_ref.call("advance_age")

func _on_god(name: String) -> void:
	main_ref.call("choose_god", name)

func _on_power(pid: String) -> void:
	main_ref.call("use_power", pid)

func _on_stop() -> void:
	main_ref.call("stop_selected")

func _on_delete() -> void:
	main_ref.call("delete_selected")

func _on_pause() -> void:
	main_ref.call("toggle_pause")

func _on_speed(s: float) -> void:
	main_ref.call("set_speed", s)

func _on_tribute(to: int, kind: String, amount: float) -> void:
	main_ref.call("tribute", 0, to, kind, amount)

func _on_new_skirmish() -> void:
	var maps: Array = GameData.random_maps()
	var seed := randi()
	var civs := ["greek", "egyptian"]
	var gods := ["Zeus", "Ra"]
	if randf() < 0.5:
		civs = ["norse", "atlantean"]
		gods = ["Thor", "Kronos"]
	main_ref.call("start_skirmish", {
		"map": str(maps[seed % maps.size()]),
		"players": 2, "civs": civs, "gods": gods,
		"teams": [0, 1], "pop_cap": 300, "seed": seed,
		"difficulty": ["Balanced", "Aggressive", "Defensive", "Rusher"][seed % 4],
		"mode": ["Supremacy", "Conquest", "Deathmatch", "Lightning"][seed % 4],
	})
	_close_all()

func _on_campaigns() -> void:
	var vb: VBoxContainer = menu_panel.get_child(0).get_child(0)
	_clear(vb)
	vb.add_child(_label("Campaigns", 16, GOLD))
	for c in CampaignData.campaigns():
		var name := str(c)
		var row := HBoxContainer.new()
		row.add_child(_label("%s (%d missions)" % [name, CampaignData.mission_count(name)], 12))
		row.add_child(_button("Start", Callable(self, "_on_campaign_start").bind(name, 0), 10))
		row.add_child(_button("Continue", Callable(self, "_on_campaign_start").bind(name, 0), 10))
		vb.add_child(row)
	# Mission list of the first campaign, for direct selection
	vb.add_child(_label("Fall of the Trident — missions", 13, GOLD))
	var names: Array = (GameData.campaign_missions() as Dictionary).get("Fall of the Trident", [])
	for i in range(names.size()):
		vb.add_child(_button("%d. %s" % [i + 1, str(names[i])], Callable(self, "_on_campaign_start").bind("Fall of the Trident", i), 11))
	vb.add_child(_button("Back", Callable(self, "toggle_menu")))

func _on_campaign_start(campaign: String, idx: int) -> void:
	main_ref.call("start_mission", campaign, idx)
	_close_all()

func _on_editor_toggle() -> void:
	main_ref.call("toggle_editor")

func _on_save(slot: String) -> void:
	main_ref.call("save_slot", slot)

func _on_load(slot: String) -> void:
	main_ref.call("load_slot", slot)

func open_save_dialog() -> void:
	_fill_save_panel(true)
	save_panel.visible = true

func open_load_dialog() -> void:
	_fill_save_panel(false)
	save_panel.visible = true

func _fill_save_panel(saving: bool) -> void:
	var vb: VBoxContainer = save_panel.get_child(0).get_child(0)
	_clear(vb)
	vb.add_child(_label("Save Game" if saving else "Load Game", 16, GOLD))
	if saving:
		var row := HBoxContainer.new()
		var edit := LineEdit.new()
		edit.text = "mysave"
		edit.custom_minimum_size = Vector2(180.0, 0.0)
		row.add_child(edit)
		row.add_child(_button("Save", Callable(self, "_on_save_from_field").bind(edit), 11))
		vb.add_child(row)
	var saves: Array = main_ref.call("save_list")
	if saves.is_empty():
		vb.add_child(_label("No saves yet", 12))
	for s in saves:
		var row2 := HBoxContainer.new()
		row2.add_child(_label(str(s), 12))
		if saving:
			row2.add_child(_button("Overwrite", Callable(self, "_on_save").bind(str(s)), 10))
		else:
			row2.add_child(_button("Load", Callable(self, "_on_load").bind(str(s)), 10))
		vb.add_child(row2)
	vb.add_child(_button("Close", Callable(self, "_close_all")))

func _on_save_from_field(edit: LineEdit) -> void:
	main_ref.call("save_slot", edit.text)

func restart_match() -> void:
	main_ref.call("restart_match")
	_close_all()

func resign() -> void:
	main_ref.call("resign")
	_close_all()

# --- main-driven updates -------------------------------------------------

func _draw() -> void:
	if main_ref == null:
		return
	if not bool(main_ref.get("dragging")):
		return
	var a: Vector2 = main_ref.get("drag_start")
	var b: Vector2 = main_ref.get("drag_now")
	var r := Rect2(a, b - a).abs()
	draw_rect(r, Color(0.4, 1.0, 0.5, 0.12), true)
	draw_rect(r, Color(0.4, 1.0, 0.5, 0.85), false, 1.5)

func refresh() -> void:
	queue_redraw()
	var players: Array = main_ref.get("players")
	if players.is_empty():
		return
	var p0: Dictionary = players[0]
	var res: Dictionary = p0["res"]
	for key in res_labels.keys():
		var v := float(res.get(key, 0.0))
		(res_labels[key] as Label).text = "%s: %d" % [str(key).capitalize(), int(v)]
	pop_label.text = "Pop: %d/%d" % [int(main_ref.call("pop_used", 0)), int(main_ref.call("pop_cap", 0))]
	var age: int = int(main_ref.call("age_of", 0))
	age_label.text = str(GameData.ages()[mini(age, 3)]["name"])
	_refresh_powers()
	if minimap:
		minimap.queue_redraw()
	var sig := _selection_signature()
	if sig != sel_sig:
		sel_sig = sig
		_rebuild_commands()
	if banner_timer > 0.0:
		banner_timer -= get_process_delta_time()
		banner_label.modulate.a = clampf(banner_timer, 0.0, 1.0)
		if banner_timer <= 0.0:
			banner_label.visible = false
	if cine_timer > 0.0:
		cine_timer -= get_process_delta_time()
		if cine_timer <= 0.0:
			cine_index += 1
			_show_cine_line()

func _refresh_powers() -> void:
	if power_bar == null:
		return
	var powers: Array = main_ref.call("active_powers", 0)
	var count := powers.size()
	if power_bar.get_child_count() == count:
		return
	_clear(power_bar)
	for pw in powers:
		var d: Dictionary = pw
		power_bar.add_child(_button(str(d.get("name", "")), Callable(self, "_on_power").bind(str(d.get("id", ""))), 10))

func _selection_signature() -> String:
	var sel: Array = main_ref.get("selection")
	var parts: Array = []
	for e in sel:
		if is_instance_valid(e):
			parts.append(str(e.get_instance_id()))
	return ",".join(parts)

func _rebuild_commands() -> void:
	_clear(cmd_box)
	_clear(queue_row)
	var sel: Array = main_ref.get("selection")
	if sel.is_empty():
		info_label.text = "No selection"
		return
	var us: Array = main_ref.call("selected_units")
	var bs: Array = main_ref.call("selected_buildings")
	if us.size() > 0:
		var first: UnitEntity = us[0]
		var d: Dictionary = first.data
		var text := "%d selected — %s" % [us.size(), str(d.get("name", ""))]
		if bool(d.get("villager", false)) or bool(d.get("ship", false)):
			text = "%d selected — %s" % [us.size(), str(d.get("name", ""))]
		if first.carry_amount > 0.0:
			text += " — carrying %d %s" % [int(first.carry_amount), first.carry_kind]
		info_label.text = text
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.add_child(_button("Stop", Callable(self, "_on_stop"), 11))
		row.add_child(_button("Delete", Callable(self, "_on_delete"), 11))
		cmd_box.add_child(row)
		if bool(first.data.get("villager", false)):
			var grid := HFlowContainer.new()
			grid.add_theme_constant_override("h_separation", 4)
			grid.add_theme_constant_override("v_separation", 4)
			for bid in GameData.buildings().keys():
				var bd: Dictionary = GameData.buildings()[bid]
				var cost: Dictionary = bd.get("cost", {})
				var label := "%s" % str(bd.get("name", bid))
				if not cost.is_empty():
					label += " (%dW %dG)" % [int(float(cost.get("wood", 0.0))), int(float(cost.get("gold", 0.0)))]
				grid.add_child(_button(label, Callable(self, "_on_place").bind(str(bid)), 10))
			cmd_box.add_child(grid)
		return
	if bs.size() > 0:
		var b: BuildingEntity = bs[0]
		info_label.text = "%s — %d/%d HP%s" % [
			str(b.data.get("name", b.building_id)), int(b.hp), int(b.max_hp),
			"" if b.built_ratio >= 0.999 else " — building %d%%" % int(b.built_ratio * 100.0)]
		# Production queue
		for i in range(b.queue.size()):
			var item: Dictionary = b.queue[i]
			var qb := _button("%s" % str(item.get("id", "")), Callable(self, "_on_cancel").bind(b, i), 10)
			queue_row.add_child(qb)
		var units: Array = main_ref.call("units_for_building", b, b.player)
		if units.size() > 0:
			var hf := HFlowContainer.new()
			hf.add_theme_constant_override("h_separation", 4)
			hf.add_theme_constant_override("v_separation", 4)
			for u in units:
				var ud: Dictionary = u
				hf.add_child(_button(str(ud.get("name", "")), Callable(self, "_on_train").bind(str(ud.get("id", ""))), 10))
			cmd_box.add_child(hf)
		var techs: Array = main_ref.call("techs_for_building", b, b.player)
		if techs.size() > 0:
			var hf2 := HFlowContainer.new()
			hf2.add_theme_constant_override("h_separation", 4)
			hf2.add_theme_constant_override("v_separation", 4)
			for t in techs:
				var td: Dictionary = t
				hf2.add_child(_button(str(td.get("name", "")), Callable(self, "_on_research").bind(str(td.get("id", ""))), 10))
			cmd_box.add_child(hf2)
		if b.building_id == "town_center":
			cmd_box.add_child(_button("Advance Age", Callable(self, "_on_advance_age"), 11))

func set_objectives(lines: Array) -> void:
	if objectives_box == null:
		return
	_clear(objectives_box)
	for l in lines:
		objectives_box.add_child(_label("• %s" % str(l), 12))

func banner(text: String, secs: float) -> void:
	banner_label.text = text
	banner_label.visible = true
	banner_label.modulate.a = 1.0
	banner_timer = maxf(secs, 0.5)

func notify(text: String) -> void:
	if notif_box == null:
		return
	while notif_box.get_child_count() >= 5:
		var first := notif_box.get_child(0)
		notif_box.remove_child(first)
		first.queue_free()
	notif_box.add_child(_label(text, 12, Color(0.95, 0.92, 0.7)))

func set_placement_hint(text: String) -> void:
	placement_label.text = text

func set_paused(on: bool) -> void:
	if pause_label:
		pause_label.visible = on
		if on:
			notify("Paused")

func on_selection_changed() -> void:
	sel_sig = ""
	_rebuild_commands()

func open_god_choice(options: Array) -> void:
	var vb: VBoxContainer = god_panel.get_child(0).get_child(0)
	_clear(vb)
	vb.add_child(_label("Choose a God", 16, GOLD))
	for o in options:
		var d: Dictionary = o
		var row := HBoxContainer.new()
		row.add_child(_button(str(d.get("name", "")), Callable(self, "_on_god").bind(str(d.get("name", ""))), 12))
		row.add_child(_label(str(d.get("desc", "")), 11))
		vb.add_child(row)
	god_panel.visible = true

func close_god_choice() -> void:
	god_panel.visible = false

func show_postgame(data: Dictionary) -> void:
	var vb: VBoxContainer = postgame_panel.get_child(0).get_child(0)
	_clear(vb)
	var won := bool(data.get("won", false))
	vb.add_child(_label("Victory" if won else "Defeat", 22, GOLD if won else Color(0.95, 0.45, 0.4)))
	vb.add_child(_label("Time: %d:%02d" % [int(float(data.get("time", 0.0))) / 60, int(float(data.get("time", 0.0))) % 60], 13))
	vb.add_child(_label("Units trained: %d" % int(data.get("trained", 0)), 12))
	vb.add_child(_label("Buildings built: %d" % int(data.get("built", 0)), 12))
	vb.add_child(_label("Kills: %d   Losses: %d" % [int(data.get("kills", 0)), int(data.get("losses", 0))], 12))
	vb.add_child(_label("Resources gathered: %d" % int(float(data.get("gathered", 0.0))), 12))
	vb.add_child(_label("Scores", 15, GOLD))
	for row in data.get("score", []):
		var r: Dictionary = row
		vb.add_child(_label("%s — %d" % [str(r.get("name", "")), int(r.get("score", 0))], 12))
	var campaign := str(data.get("campaign", ""))
	if campaign != "":
		vb.add_child(_button("Next Mission", Callable(self, "_on_next_mission")))
	vb.add_child(_button("Restart", Callable(self, "restart_match")))
	vb.add_child(_button("Close", Callable(self, "_close_all")))
	postgame_panel.visible = true

func _on_next_mission() -> void:
	main_ref.call("next_mission")
	_close_all()

func show_cinematic(lines: Array) -> void:
	cine_lines = lines.duplicate()
	cine_index = 0
	cine_panel.visible = true
	_show_cine_line()

func _show_cine_line() -> void:
	if cine_index >= cine_lines.size():
		cine_panel.visible = false
		cine_timer = 0.0
		return
	cine_label.text = str(cine_lines[cine_index])
	cine_timer = 2.6

func is_cinematic_playing() -> bool:
	return cine_panel != null and cine_panel.visible

func update_fog_overlay() -> void:
	pass

func set_editor_mode(on: bool) -> void:
	if editor_panel:
		editor_panel.visible = on
		if on:
			_fill_editor_panel()
	if menu_panel:
		menu_panel.visible = false

func toggle_editor_panel(on: bool) -> void:
	var editor_obj = main_ref.get("editor")
	var active := false
	if editor_obj:
		active = bool(editor_obj.get("active"))
	if on != active:
		main_ref.call("toggle_editor")

func _fill_editor_panel() -> void:
	var vb: VBoxContainer = editor_panel.get_child(0).get_child(0)
	_clear(vb)
	vb.add_child(_label("Scenario Editor — Tab to close", 16, GOLD))
	var editor_obj = main_ref.get("editor")
	vb.add_child(_label("Buildings", 13, GOLD))
	var hf := HFlowContainer.new()
	hf.add_theme_constant_override("h_separation", 3)
	hf.add_theme_constant_override("v_separation", 3)
	for bid in GameData.buildings().keys():
		hf.add_child(_button(str(GameData.buildings()[bid]["name"]), Callable(self, "_on_brush").bind("building", str(bid)), 10))
	vb.add_child(hf)
	vb.add_child(_label("Units", 13, GOLD))
	var hf2 := HFlowContainer.new()
	hf2.add_theme_constant_override("h_separation", 3)
	hf2.add_theme_constant_override("v_separation", 3)
	for uid in GameData.units().keys():
		hf2.add_child(_button(str(GameData.units()[uid]["name"]), Callable(self, "_on_brush").bind("unit", str(uid)), 10))
	vb.add_child(hf2)
	vb.add_child(_label("Resources", 13, GOLD))
	var hf3 := HFlowContainer.new()
	hf3.add_theme_constant_override("h_separation", 3)
	for kind in ["tree", "gold", "berry", "deer", "fish"]:
		hf3.add_child(_button(str(kind).capitalize(), Callable(self, "_on_brush").bind("resource", str(kind)), 10))
	vb.add_child(hf3)
	var row := HBoxContainer.new()
	var map_edit := LineEdit.new()
	map_edit.text = "mymap"
	map_edit.custom_minimum_size = Vector2(140.0, 0.0)
	row.add_child(map_edit)
	row.add_child(_button("Save map", Callable(self, "_on_editor_save").bind(map_edit), 11))
	vb.add_child(row)
	vb.add_child(_button("Test play", Callable(self, "_on_editor_test"), 11))
	if editor_obj:
		var maps: Array = editor_obj.call("list_maps")
		for m in maps:
			vb.add_child(_button("Load %s" % str(m), Callable(self, "_on_editor_load").bind(str(m)), 10))

func _on_brush(kind: String, id: String) -> void:
	var editor_obj = main_ref.get("editor")
	if editor_obj:
		editor_obj.call("set_brush", kind, id, 0)
		notify("Brush: %s" % id)

func _on_editor_save(edit: LineEdit) -> void:
	var editor_obj = main_ref.get("editor")
	if editor_obj:
		if editor_obj.call("save_map", edit.text):
			notify("Map saved")

func _on_editor_load(name: String) -> void:
	var editor_obj = main_ref.get("editor")
	if editor_obj:
		if editor_obj.call("load_map", name):
			notify("Map loaded")

func _on_editor_test() -> void:
	main_ref.call("toggle_editor")
	notify("Testing scenario")
