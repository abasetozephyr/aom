class_name UnitEntity
extends Node3D

var data: Dictionary = {}
var player: int = 0
var hp: float = 100.0
var max_hp: float = 100.0
var selected: bool = false
var flying: bool = false
var carried: Node3D = null
var carried_by: Node3D = null
var attack_timer: float = 0.0
var anim_time: float = 0.0
var is_moving: bool = false
var is_dying: bool = false
var death_timer: float = 0.0
# Runtime command state, driven by main.gd
var state: String = "idle" # idle, move, gather, return, build, attack, patrol, convert, garrison
var target_pos: Vector3 = Vector3.ZERO
var target_unit: Node3D = null
var target_node: Node3D = null
var home: Node3D = null
var carry_kind: String = ""
var carry_amount: float = 0.0
var attack_cd: float = 0.0
var work_timer: float = 0.0
var patrol: Array = []
var speed: float = 3.0
var cur_yaw: float = 0.0
var carry_mesh: MeshInstance3D = null
var paused_for: float = 0.0

var body: Node3D
var weapon_pivot: Node3D
var leg_l: Node3D
var leg_r: Node3D
var ring: MeshInstance3D
var hp_fg: MeshInstance3D
var hp_bg: MeshInstance3D
var accent: Color = Color.WHITE

func _mat(c: Color, emis: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if emis:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.7
	return m

func _box(parent: Node, size: Vector3, pos: Vector3, c: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _mat(c)
	parent.add_child(mi)
	return mi

func _sphere(parent: Node, r: float, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(c)
	parent.add_child(mi)
	return mi

func _cyl(parent: Node, r_top: float, r_bot: float, h: float, pos: Vector3, c: Color, rot: Vector3 = Vector3.ZERO, segs: int = 10) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = h
	mesh.radial_segments = segs
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _mat(c)
	parent.add_child(mi)
	return mi

func setup(p_data: Dictionary, p_player: int, p_accent: Color, pos: Vector3) -> void:
	data = p_data
	player = p_player
	accent = p_accent
	global_position = pos
	max_hp = float(data.get("hp", 100.0))
	hp = max_hp
	var cat: String = str(data.get("cat", "infantry"))
	var id: String = str(data.get("id", ""))
	var s: float = float(data.get("scale", 1.0))
	flying = id in ["roc", "phoenix", "caladria", "stymphalian", "ancestor", "valkyrie"]
	speed = float(data.get("speed", 3.0))
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	var skin := Color(0.9, 0.7, 0.55)
	var steel := Color(0.62, 0.65, 0.7)
	if cat == "ship":
		_build_ship(s, id)
	elif cat == "cavalry" or id in ["centaur", "war_elephant"]:
		_build_rider(s, id, skin)
	elif cat == "siege":
		_build_siege(s, id)
	elif id in ["nemean_lion", "fenris"]:
		_build_beast(s, id, Color(0.75, 0.55, 0.3))
	elif id in ["roc", "phoenix", "caladria", "stymphalian", "ancestor", "valkyrie"]:
		_build_flyer(s, id)
	else:
		_build_humanoid(s, id, skin, steel)
	# Selection ring
	ring = MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.85 * s
	rm.bottom_radius = 0.85 * s
	rm.height = 0.06
	rm.radial_segments = 20
	ring.mesh = rm
	ring.position = Vector3(0, 0.05, 0)
	var rmat := StandardMaterial3D.new()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(0.2, 1.0, 0.3, 0.55)
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.visible = false
	add_child(ring)
	# HP bar (billboard quads)
	var bar_y := 2.1 * s + (0.9 if flying else 0.0)
	hp_bg = MeshInstance3D.new()
	var q1 := QuadMesh.new()
	q1.size = Vector2(1.3 * s, 0.16)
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
	q2.size = Vector2(1.24 * s, 0.11)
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

func _build_humanoid(s: float, id: String, skin: Color, steel: Color) -> void:
	var tunic: Color = accent
	if bool(data.get("hero", false)):
		tunic = Color(0.85, 0.65, 0.2)
	if str(data.get("cat","")) == "myth":
		tunic = Color(0.55, 0.4, 0.3)
	leg_l = Node3D.new(); leg_l.position = Vector3(-0.14 * s, 0.45 * s, 0); body.add_child(leg_l)
	_box(leg_l, Vector3(0.18, 0.5, 0.2) * s, Vector3(0, -0.22 * s, 0), Color(0.35, 0.28, 0.2))
	leg_r = Node3D.new(); leg_r.position = Vector3(0.14 * s, 0.45 * s, 0); body.add_child(leg_r)
	_box(leg_r, Vector3(0.18, 0.5, 0.2) * s, Vector3(0, -0.22 * s, 0), Color(0.35, 0.28, 0.2))
	_box(body, Vector3(0.55, 0.65, 0.32) * s, Vector3(0, 0.78 * s, 0), tunic)
	_sphere(body, 0.26 * s, Vector3(0, 1.32 * s, 0), skin)
	if bool(data.get("hero", false)):
		_box(body, Vector3(0.5, 0.8, 0.08) * s, Vector3(0, 0.75 * s, -0.22 * s), Color(0.8, 0.25, 0.15))
		_sphere(body, 0.3 * s, Vector3(0, 1.56 * s, 0), Color(0.9, 0.75, 0.25))
	# Myth extras
	if id == "minotaur":
		_cyl(body, 0.02, 0.09, 0.5 * s, Vector3(-0.3 * s, 1.45 * s, 0), Color(0.9, 0.85, 0.7), Vector3(0, 0, 1.1))
		_cyl(body, 0.02, 0.09, 0.5 * s, Vector3(0.3 * s, 1.45 * s, 0), Color(0.9, 0.85, 0.7), Vector3(0, 0, -1.1))
	if id == "cyclops":
		_sphere(body, 0.13 * s, Vector3(0, 1.38 * s, 0.22 * s), Color(1, 0.2, 0.1))
	if id == "hydra":
		for i in range(-1, 3):
			_cyl(body, 0.1 * s, 0.14 * s, 0.8 * s, Vector3(float(i - 1) * 0.3 * s, 1.3 * s, 0.25 * s), Color(0.4, 0.6, 0.35), Vector3(0.5, 0, float(i - 1) * 0.4))
			_sphere(body, 0.17 * s, Vector3(float(i - 1) * 0.42 * s, 1.65 * s, 0.45 * s), Color(0.5, 0.7, 0.4))
	if id == "anubite":
		_box(body, Vector3(0.3, 0.5, 0.3) * s, Vector3(0, 1.55 * s, 0), Color(0.15, 0.12, 0.1))
		_cyl(body, 0.06, 0.1, 0.45 * s, Vector3(-0.2 * s, 1.85 * s, 0), Color(0.15, 0.12, 0.1), Vector3(0, 0, 0.7))
		_cyl(body, 0.06, 0.1, 0.45 * s, Vector3(0.2 * s, 1.85 * s, 0), Color(0.15, 0.12, 0.1), Vector3(0, 0, -0.7))
	# Weapon pivot (right arm)
	weapon_pivot = Node3D.new()
	weapon_pivot.position = Vector3(0.38 * s, 1.0 * s, 0)
	body.add_child(weapon_pivot)
	var cat: String = str(data.get("cat", ""))
	if cat == "archer" or id in ["pharaoh", "priest", "wadjet"]:
		_cyl(weapon_pivot, 0.035 * s, 0.035 * s, 0.85 * s, Vector3(0.15 * s, 0.1 * s, 0), Color(0.45, 0.3, 0.15), Vector3(0, 0, 0.5))
		_box(weapon_pivot, Vector3(0.06, 0.5, 0.06) * s, Vector3(0.3 * s, 0.35 * s, 0), Color(0.7, 0.55, 0.3), Vector3(0, 0, 0.4))
	elif cat == "civilian":
		_box(weapon_pivot, Vector3(0.08, 0.7, 0.08) * s, Vector3(0.1 * s, -0.2 * s, 0.1 * s), Color(0.5, 0.35, 0.18), Vector3(0.6, 0, 0))
	else:
		_box(weapon_pivot, Vector3(0.09, 0.85, 0.09) * s, Vector3(0.08 * s, 0.35 * s, 0), steel if not bool(data.get("hero", false)) else Color(1.0, 0.85, 0.3), Vector3(0, 0, -0.35))
		_box(weapon_pivot, Vector3(0.3, 0.28, 0.05) * s, Vector3(-0.18 * s, 0.05 * s, 0), Color(0.75, 0.55, 0.2))

func _build_rider(s: float, id: String, skin: Color) -> void:
	var hide := Color(0.45, 0.3, 0.18)
	if id == "war_elephant":
		hide = Color(0.55, 0.53, 0.5)
	if id == "centaur":
		hide = Color(0.6, 0.45, 0.3)
	_box(body, Vector3(0.85, 0.8, 1.7) * s, Vector3(0, 1.0 * s, 0), hide)
	_box(body, Vector3(0.5, 0.7, 0.5) * s, Vector3(0, 1.3 * s, 0.95 * s), hide, Vector3(0.5, 0, 0))
	_sphere(body, 0.22 * s, Vector3(0, 1.45 * s, 1.15 * s), hide)
	if id == "war_elephant":
		_cyl(body, 0.12 * s, 0.18 * s, 1.0 * s, Vector3(0, 0.8 * s, 1.35 * s), hide, Vector3(0.9, 0, 0))
		_box(body, Vector3(0.7, 0.7, 0.1) * s, Vector3(-0.5 * s, 1.3 * s, 0.9 * s), hide)
		_box(body, Vector3(0.7, 0.7, 0.1) * s, Vector3(0.5 * s, 1.3 * s, 0.9 * s), hide)
	for lx in [-0.3, 0.3]:
		for lz in [-0.6, 0.6]:
			var piv := Node3D.new()
			piv.position = Vector3(lx * s, 0.75 * s, lz * s)
			body.add_child(piv)
			_box(piv, Vector3(0.2, 0.75, 0.2) * s, Vector3(0, -0.35 * s, 0), hide)
			if lx < 0 and lz < 0:
				leg_l = piv
			elif lx > 0 and lz > 0:
				leg_r = piv
	# Rider (not for centaur: rider is human half)
	_box(body, Vector3(0.5, 0.6, 0.3) * s, Vector3(0, 1.7 * s, -0.15 * s), accent if id != "centaur" else Color(0.85, 0.65, 0.45))
	_sphere(body, 0.24 * s, Vector3(0, 2.15 * s, -0.15 * s), skin)
	if id == "minotaur":
		_cyl(body, 0.02, 0.08, 0.4, Vector3(-0.28, 2.3, -0.1), Color(0.9, 0.85, 0.7), Vector3(0, 0, 1.1))
		_cyl(body, 0.02, 0.08, 0.4, Vector3(0.28, 2.3, -0.1), Color(0.9, 0.85, 0.7), Vector3(0, 0, -1.1))
	weapon_pivot = Node3D.new()
	weapon_pivot.position = Vector3(0.35 * s, 1.9 * s, 0)
	body.add_child(weapon_pivot)
	_box(weapon_pivot, Vector3(0.08, 1.2, 0.08) * s, Vector3(0.1, 0.4, 0.3), Color(0.65, 0.65, 0.7), Vector3(0.9, 0, 0))

func _build_beast(s: float, id: String, hide: Color) -> void:
	_box(body, Vector3(0.8, 0.75, 1.6) * s, Vector3(0, 0.85 * s, 0), hide)
	_box(body, Vector3(0.55, 0.6, 0.6) * s, Vector3(0, 1.1 * s, 0.95 * s), hide, Vector3(0.4, 0, 0))
	_sphere(body, 0.24 * s, Vector3(0, 1.25 * s, 1.2 * s), hide)
	for lx in [-0.28, 0.28]:
		for lz in [-0.55, 0.55]:
			var piv := Node3D.new()
			piv.position = Vector3(lx * s, 0.6 * s, lz * s)
			body.add_child(piv)
			_box(piv, Vector3(0.18, 0.6, 0.18) * s, Vector3(0, -0.28 * s, 0), hide)
			if lx < 0 and lz < 0:
				leg_l = piv
			elif lx > 0 and lz > 0:
				leg_r = piv
	weapon_pivot = Node3D.new()
	weapon_pivot.position = Vector3(0, 1.1 * s, 1.1 * s)
	body.add_child(weapon_pivot)
	_box(weapon_pivot, Vector3(0.2, 0.5, 0.3) * s, Vector3(0, -0.1, 0.3), Color(0.9, 0.9, 0.9))

func _build_flyer(s: float, id: String) -> void:
	var col := Color(0.8, 0.75, 0.7)
	if id == "phoenix":
		col = Color(0.95, 0.5, 0.15)
	elif id == "roc":
		col = Color(0.55, 0.4, 0.25)
	elif id == "valkyrie":
		col = Color(0.9, 0.9, 0.95)
	elif id == "ancestor":
		col = Color(0.7, 0.6, 0.4)
	_box(body, Vector3(0.6, 0.5, 1.3) * s, Vector3(0, 0, 0), col)
	_sphere(body, 0.3 * s, Vector3(0, 0.15 * s, 0.75 * s), col)
	var wl := Node3D.new(); wl.position = Vector3(-0.3 * s, 0.2 * s, 0); body.add_child(wl)
	_box(wl, Vector3(1.3, 0.1, 0.6) * s, Vector3(-0.65 * s, 0, 0), col.darkened(0.15))
	var wr := Node3D.new(); wr.position = Vector3(0.3 * s, 0.2 * s, 0); body.add_child(wr)
	_box(wr, Vector3(1.3, 0.1, 0.6) * s, Vector3(0.65 * s, 0, 0), col.darkened(0.15))
	leg_l = wl; leg_r = wr
	weapon_pivot = Node3D.new()
	weapon_pivot.position = Vector3(0, 0, 0.8 * s)
	body.add_child(weapon_pivot)
	_box(weapon_pivot, Vector3(0.25, 0.25, 0.5) * s, Vector3(0, -0.1, 0.2), Color(0.95, 0.85, 0.4))

func _build_siege(s: float, id: String) -> void:
	var wood := Color(0.5, 0.35, 0.18)
	_box(body, Vector3(0.9, 0.5, 1.8) * s, Vector3(0, 0.75 * s, 0), wood)
	_box(body, Vector3(0.25, 1.0, 0.25) * s, Vector3(-0.35 * s, 1.2 * s, 0.6 * s), wood)
	_box(body, Vector3(0.25, 1.0, 0.25) * s, Vector3(0.35 * s, 1.2 * s, 0.6 * s), wood)
	_box(body, Vector3(0.9, 0.25, 0.25) * s, Vector3(0, 1.65 * s, 0.35 * s), wood, Vector3(0.6, 0, 0))
	for wx in [-0.55, 0.55]:
		_cyl(body, 0.45 * s, 0.45 * s, 0.15 * s, Vector3(wx * s, 0.45 * s, -0.4 * s), Color(0.4, 0.3, 0.18), Vector3(0, 0, PI / 2.0))
		_cyl(body, 0.45 * s, 0.45 * s, 0.15 * s, Vector3(wx * s, 0.45 * s, 0.55 * s), Color(0.4, 0.3, 0.18), Vector3(0, 0, PI / 2.0))
	if tile_is_ram(id):
		_cyl(body, 0.2 * s, 0.28 * s, 1.6 * s, Vector3(0, 0.8 * s, 1.1 * s), Color(0.6, 0.6, 0.62), Vector3(PI / 2.0, 0, 0))
	weapon_pivot = Node3D.new()
	weapon_pivot.position = Vector3(0, 1.6 * s, 0.3 * s)
	body.add_child(weapon_pivot)
	_box(weapon_pivot, Vector3(1.0, 0.15, 0.15) * s, Vector3(0, 0.1, 0.3), Color(0.65, 0.65, 0.68))

func tile_is_ram(id: String) -> bool:
	return id == "ram" or id == "helepolis"

func _build_ship(s: float, id: String) -> void:
	var hull := Color(0.45, 0.3, 0.16)
	if id == "man_owar":
		hull = Color(0.85, 0.65, 0.25)
	_box(body, Vector3(1.1, 0.6, 2.6) * s, Vector3(0, 0.35 * s, 0), hull)
	_box(body, Vector3(0.8, 0.5, 0.9) * s, Vector3(0, 0.5 * s, 1.6 * s), hull, Vector3(0, 0.785, 0))
	_box(body, Vector3(0.8, 0.5, 0.9) * s, Vector3(0, 0.5 * s, -1.6 * s), hull, Vector3(0, 0.785, 0))
	_cyl(body, 0.09 * s, 0.09 * s, 2.0 * s, Vector3(0, 1.4 * s, 0), Color(0.4, 0.28, 0.15))
	var sail := _box(body, Vector3(1.6, 1.2, 0.08) * s, Vector3(0, 1.5 * s, 0.05), Color(0.92, 0.88, 0.78))
	sail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if id == "ship_siege":
		_box(body, Vector3(1.2, 0.7, 1.2) * s, Vector3(0, 0.85 * s, 0.5 * s), Color(0.55, 0.4, 0.2))
	weapon_pivot = Node3D.new()
	weapon_pivot.position = Vector3(0.6 * s, 0.8 * s, 0.8 * s)
	body.add_child(weapon_pivot)
	_box(weapon_pivot, Vector3(0.12, 0.12, 0.7) * s, Vector3(0, 0, 0.3), Color(0.3, 0.25, 0.2))

func set_selected(on: bool, friendly: bool) -> void:
	selected = on	if ring:
		ring.visible = on
		var m := ring.material_override as StandardMaterial3D
		if m:
			m.albedo_color = Color(0.25, 1.0, 0.35, 0.55) if friendly else Color(1.0, 0.3, 0.25, 0.55)

func set_hp_ratio(r: float) -> void:
	var rr: float = clampf(r, 0.0, 1.0)
	if hp_fg:
		hp_fg.scale.x = rr
		var m := hp_fg.material_override as StandardMaterial3D
		if m:
			m.albedo_color = Color(0.3, 1.0, 0.3) if rr > 0.35 else Color(1.0, 0.6, 0.15) if rr > 0.15 else Color(1.0, 0.25, 0.2)
	var show_bar: bool = rr < 0.999
	if hp_bg:
		hp_bg.visible = show_bar
	if hp_fg:
		hp_fg.visible = show_bar

func play_attack() -> void:
	attack_timer = 0.38

func set_carry(kind: String, amount: float) -> void:
	carry_kind = kind
	carry_amount = amount
	if carry_mesh == null:
		carry_mesh = _box(body, Vector3(0.34, 0.34, 0.34) * float(data.get("scale", 1.0)), Vector3(0.42, 0.95, 0.22), Color(0.7, 0.55, 0.25))
	if carry_mesh:
		carry_mesh.visible = amount > 0.0
		var m := carry_mesh.material_override as StandardMaterial3D
		if m:
			match kind:
				"food":
					m.albedo_color = Color(0.85, 0.35, 0.3)
				"wood":
					m.albedo_color = Color(0.6, 0.4, 0.2)
				"gold":
					m.albedo_color = Color(0.95, 0.8, 0.25)
				_:
					m.albedo_color = Color(0.7, 0.55, 0.25)

func start_death() -> void:
	is_dying = true
	death_timer = 0.0
	if ring:
		ring.visible = false

func update_visual(delta: float) -> void:
	anim_time += delta
	if is_dying:
		death_timer += delta
		if body:
			body.rotation.z = clampf(death_timer * 2.2, 0.0, PI / 2.0)
			body.position.y = -clampf((death_timer - 0.7) * 0.8, 0.0, 2.0)
		return
	var s: float = float(data.get("scale", 1.0))
	var bob_speed := 9.0 if is_moving else 2.2
	var bob_amp := 0.07 * s if is_moving else 0.02 * s
	if body:
		body.position.y = absf(sin(anim_time * bob_speed)) * bob_amp + (1.1 if flying else 0.0)
		if flying:
			body.position.y += sin(anim_time * 3.0) * 0.15
	if is_moving:
		var sw := sin(anim_time * 9.0) * 0.55
		if leg_l:
			leg_l.rotation.x = sw
		if leg_r:
			leg_r.rotation.x = -sw
	else:
		if leg_l:
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, delta * 8.0)
		if leg_r:
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, delta * 8.0)
	if weapon_pivot:
		if attack_timer > 0.0:
			attack_timer -= delta
			var t: float = clampf(attack_timer / 0.38, 0.0, 1.0)
			weapon_pivot.rotation.x = -sin((1.0 - t) * PI) * 1.5
		else:
			weapon_pivot.rotation.x = lerpf(weapon_pivot.rotation.x, sin(anim_time * 2.2) * 0.08, delta * 6.0)
