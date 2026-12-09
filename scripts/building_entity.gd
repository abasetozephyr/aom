class_name BuildingEntity
extends Node3D

var data: Dictionary = {}
var building_id: String = ""
var player: int = 0
var hp: float = 500.0
var max_hp: float = 500.0
var built_ratio: float = 1.0
var age_stage: int = 0
var rally_point: Vector3 = Vector3.ZERO
var has_rally: bool = false
var queue: Array = []
var garrison: Array = []
var selected: bool = false
var is_rubble: bool = false
var queue_progress: float = 0.0
var market_trade_timer: float = 0.0

var body: Node3D
var main_box: MeshInstance3D
var ring: MeshInstance3D
var hp_fg: MeshInstance3D
var hp_bg: MeshInstance3D
var scaffold: Node3D
var rubble: Node3D
var trim_nodes: Array = []
var accent: Color = Color.WHITE

func _mat(c: Color, emis: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if emis:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.6
	return m

func _box(parent: Node, size: Vector3, pos: Vector3, c: Color, emis: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(c, emis)
	parent.add_child(mi)
	return mi

func _cyl(parent: Node, r_top: float, r_bot: float, h: float, pos: Vector3, c: Color, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = h
	mesh.radial_segments = segs
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(c)
	parent.add_child(mi)
	return mi

func setup(p_data: Dictionary, p_id: String, p_player: int, p_accent: Color, pos: Vector3) -> void:
	data = p_data
	building_id = p_id
	player = p_player
	accent = p_accent
	global_position = pos
	max_hp = float(data.get("hp", 500.0))
	hp = max_hp
	var r: float = float(data.get("radius", 2.0))
	var h: float = float(data.get("height", 2.0))
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	var stone := Color(0.72, 0.68, 0.6)
	var wood := Color(0.55, 0.4, 0.22)
	var wall_col: Color = stone
	if p_id in ["house", "granary", "lumber_camp", "mining_camp", "farm", "dock"]:
		wall_col = wood
	if pos.y < -0.5:
		wall_col = wood
	main_box = _box(body, Vector3(r * 1.7, h, r * 1.4), Vector3(0, h * 0.5, 0), wall_col)
	# Roof (4-sided pyramid) for most buildings
	if p_id not in ["farm", "dock", "wall", "titan_gate", "lighthouse", "mirror_tower", "sky_passage", "monument"]:
		var roof := _cyl(body, 0.05, r * 1.15, h * 0.55, Vector3(0, h + h * 0.27, 0), Color(0.6, 0.35, 0.2), 4)
		roof.rotation.y = PI / 4.0
	# Door + banner
	_box(body, Vector3(r * 0.4, h * 0.55, 0.1), Vector3(0, h * 0.28, r * 0.72), Color(0.25, 0.18, 0.1))
	var banner := _box(body, Vector3(r * 0.5, h * 0.4, 0.06), Vector3(0, h * 0.75, r * 0.74), accent)
	banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Gold trim (shown in later ages)
	var trim := _box(body, Vector3(r * 1.74, 0.12, r * 1.44), Vector3(0, h * 0.92, 0), Color(0.95, 0.8, 0.3), true)
	trim.visible = false
	trim_nodes.append(trim)
	match p_id:
		"farm":
			main_box.size = Vector3(r * 1.8, 0.25, r * 1.8)
			main_box.position.y = 0.12
			_box(body, Vector3(r * 1.6, 0.12, r * 1.6), Vector3(0, 0.3, 0), Color(0.45, 0.35, 0.18))
			for i in range(-2, 3):
				_box(body, Vector3(r * 1.5, 0.3, 0.18), Vector3(0, 0.42, float(i) * r * 0.32), Color(0.85, 0.7, 0.3))
		"dock":
			for i in range(-2, 3):
				_box(body, Vector3(r * 1.9, 0.18, 0.5), Vector3(0, 0.45, float(i) * r * 0.36), wood)
		"wall":
			main_box.size = Vector3(r * 3.4, h, r * 0.8)
		"tower", "lighthouse", "mirror_tower":
			main_box.size = Vector3(r * 1.1, h, r * 1.1)
			_box(body, Vector3(r * 1.4, 0.5, r * 1.4), Vector3(0, h + 0.25, 0), stone)
			var lamp_col := Color(1.0, 0.85, 0.4) if p_id == "lighthouse" else Color(0.75, 0.85, 1.0)
			var lamp := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.32
			sm.height = 0.64
			lamp.mesh = sm
			lamp.position = Vector3(0, h + 0.85, 0)
			lamp.material_override = _mat(lamp_col, true)
			body.add_child(lamp)
		"monument":
			var ob := _cyl(body, 0.05, r * 0.55, h + 1.5, Vector3(0, (h + 1.5) * 0.5, 0), Color(0.85, 0.72, 0.35), 4)
			ob.rotation.y = PI / 4.0
		"temple":
			for i in range(-2, 3):
				_cyl(body, 0.16, 0.16, h * 0.8, Vector3(float(i) * r * 0.36, h * 0.4, r * 0.85), stone, 8)
		"market":
			for sx in [-1.0, 0.0, 1.0]:
				_box(body, Vector3(r * 0.5, 0.7, r * 0.5), Vector3(sx * r * 0.7, 0.35, r * 0.95), wood)
				_cyl(body, 0.05, r * 0.5, 0.7, Vector3(sx * r * 0.7, 1.05, r * 0.95), accent.lightened(0.15), 4)
		"wonder":
			_box(body, Vector3(r * 0.8, h * 0.8, r * 0.8), Vector3(0, h + h * 0.35, 0), stone)
			var orb := MeshInstance3D.new()
			var om := SphereMesh.new()
			om.radius = 0.5
			om.height = 1.0
			orb.mesh = om
			orb.position = Vector3(0, h * 1.85, 0)
			orb.material_override = _mat(Color(1.0, 0.85, 0.3), true)
			body.add_child(orb)
		"titan_gate":
			_cyl(body, 0.5, 0.6, h, Vector3(-r * 0.7, h * 0.5, 0), stone, 8)
			_cyl(body, 0.5, 0.6, h, Vector3(r * 0.7, h * 0.5, 0), stone, 8)
			var t := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = r * 0.55
			tm.outer_radius = r * 0.85
			t.mesh = tm
			t.position = Vector3(0, h * 0.62, 0)
			t.material_override = _mat(Color(0.85, 0.5, 0.2), true)
			body.add_child(t)
		"sky_passage":
			_cyl(body, 0.35, 0.45, h * 0.8, Vector3(-r * 0.6, h * 0.4, 0), stone, 8)
			_cyl(body, 0.35, 0.45, h * 0.8, Vector3(r * 0.6, h * 0.4, 0), stone, 8)
			var t2 := MeshInstance3D.new()
			var tm2 := TorusMesh.new()
			tm2.inner_radius = r * 0.5
			tm2.outer_radius = r * 0.75
			t2.mesh = tm2
			t2.position = Vector3(0, h * 0.85, 0)
			t2.material_override = _mat(Color(0.6, 0.85, 1.0), true)
			body.add_child(t2)
		"settlement":
			_box(body, Vector3(r * 1.2, h * 0.5, r * 1.2), Vector3(0, h * 0.25, 0), stone)
	# Scaffold (construction)
	scaffold = Node3D.new()
	add_child(scaffold)
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			_cyl(scaffold, 0.07, 0.07, h * 1.2, Vector3(cx * r * 0.95, h * 0.6, cz * r * 0.8), wood, 6)
	scaffold.visible = false
	# Rubble
	rubble = Node3D.new()
	add_child(rubble)
	for i in range(5):
		var rb := _box(rubble, Vector3(r * (0.5 + 0.15 * float(i)), 0.35, r * 0.5), Vector3(float(i - 2) * r * 0.35, 0.18, float((i * 37) % 3 - 1) * r * 0.3), Color(0.4, 0.38, 0.35))
		rb.rotation.y = float(i) * 0.7
	rubble.visible = false
	# Selection ring
	ring = MeshInstance3D.new()
	var rm2 := CylinderMesh.new()
	rm2.top_radius = r * 1.15
	rm2.bottom_radius = r * 1.15
	rm2.height = 0.07
	rm2.radial_segments = 24
	ring.mesh = rm2
	ring.position = Vector3(0, 0.06, 0)
	var rmat2 := StandardMaterial3D.new()
	rmat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat2.albedo_color = Color(0.25, 1.0, 0.35, 0.5)
	rmat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat2
	ring.visible = false
	add_child(ring)
	# HP bar
	var bar_y: float = h + 1.4
	hp_bg = MeshInstance3D.new()
	var q1 := QuadMesh.new()
	q1.size = Vector2(r * 1.5, 0.22)
	hp_bg.mesh = q1
	hp_bg.position = Vector3(0, bar_y, 0)
	var m1 := StandardMaterial3D.new()
	m1.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m1.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m1.albedo_color = Color(0, 0, 0, 0.75)
	m1.no_depth_test = true
	hp_bg.material_override = m1
	add_child(hp_bg)
	hp_fg = MeshInstance3D.new()
	var q2 := QuadMesh.new()
	q2.size = Vector2(r * 1.44, 0.16)
	hp_fg.mesh = q2
	hp_fg.position = Vector3(0, bar_y, 0.02)
	var m2 := StandardMaterial3D.new()
	m2.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m2.albedo_color = Color(0.3, 1.0, 0.3)
	m2.no_depth_test = true
	m2.render_priority = 2
	hp_fg.material_override = m2
	add_child(hp_fg)
	set_built_ratio(built_ratio)

func set_built_ratio(v: float) -> void:
	built_ratio = clampf(v, 0.0, 1.0)
	if body:
		body.scale.y = maxf(built_ratio, 0.05)
	if scaffold:
		scaffold.visible = built_ratio < 0.999 and not is_rubble

func set_age_stage(stage: int) -> void:
	age_stage = stage
	for t in trim_nodes:
		var n := t as Node3D
		if n:
			n.visible = stage >= 2

func set_selected(on: bool, friendly: bool) -> void:
	selected = on
	if ring:
		ring.visible = on and not is_rubble
		var m := ring.material_override as StandardMaterial3D
		if m:
			m.albedo_color = Color(0.25, 1.0, 0.35, 0.5) if friendly else Color(1.0, 0.3, 0.25, 0.5)

func set_hp_ratio(r: float) -> void:
	var rr: float = clampf(r, 0.0, 1.0)
	if hp_fg:
		hp_fg.scale.x = rr
	var show_bar: bool = rr < 0.999 and not is_rubble
	if hp_bg:
		hp_bg.visible = show_bar
	if hp_fg:
		hp_fg.visible = show_bar

func set_rubble() -> void:
	is_rubble = true
	if body:
		body.visible = false
	if scaffold:
		scaffold.visible = false
	if ring:
		ring.visible = false
	if rubble:
		rubble.visible = true
	if hp_bg:
		hp_bg.visible = false
	if hp_fg:
		hp_fg.visible = false
