class_name ResourceNode
extends Node3D

# A gather-able map object: tree, gold mine, berry bush, deer or fish school.
# Amounts mirror the original game's per-node yields.

var kind: String = "tree"
var amount: float = 100.0
var max_amount: float = 100.0
var player: int = -1
var radius: float = 1.0
var body: Node3D = null
var gatherers: Array = []
var anim_time: float = 0.0

const YIELDS := {
	"tree": 100.0, "gold": 800.0, "berry": 300.0, "deer": 200.0, "fish": 400.0,
}

func _mat(c: Color, emis: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if emis:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.6
	return m

func _box(size: Vector3, pos: Vector3, c: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _mat(c)
	body.add_child(mi)
	return mi

func _sphere(r: float, pos: Vector3, c: Color, emis: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 8
	mesh.rings = 5
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(c, emis)
	body.add_child(mi)
	return mi

func _cyl(r_top: float, r_bot: float, h: float, pos: Vector3, c: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = h
	mesh.radial_segments = 8
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _mat(c)
	body.add_child(mi)
	return mi

func setup(p_kind: String, p_amount: float, pos: Vector3) -> void:
	kind = p_kind
	amount = p_amount
	max_amount = p_amount
	global_position = pos
	body = Node3D.new()
	add_child(body)
	match kind:
		"tree":
			radius = 1.2
			_cyl(0.18, 0.28, 2.2, Vector3(0, 1.1, 0), Color(0.45, 0.3, 0.16))
			_sphere(1.15, Vector3(0, 2.9, 0), Color(0.22, 0.42, 0.2))
			_sphere(0.75, Vector3(0.35, 3.5, 0.2), Color(0.26, 0.5, 0.24))
		"gold":
			radius = 1.6
			_sphere(1.2, Vector3(0, 0.7, 0), Color(0.55, 0.55, 0.58))
			_sphere(0.7, Vector3(0.9, 0.45, 0.4), Color(0.5, 0.5, 0.52))
			for i in range(4):
				var a := TAU * float(i) / 4.0
				_sphere(0.24, Vector3(cos(a) * 0.9, 1.1, sin(a) * 0.9), Color(0.95, 0.8, 0.25), true)
		"berry":
			radius = 1.2
			_sphere(0.95, Vector3(0, 0.7, 0), Color(0.2, 0.42, 0.18))
			for i in range(7):
				var a := TAU * float(i) / 7.0
				_sphere(0.16, Vector3(cos(a) * 0.8, 0.85 + 0.15 * float(i % 3), sin(a) * 0.8), Color(0.85, 0.2, 0.25))
		"deer":
			radius = 1.0
			_box(Vector3(0.55, 0.55, 1.1), Vector3(0, 0.7, 0), Color(0.62, 0.45, 0.28))
			_sphere(0.28, Vector3(0, 1.0, 0.6), Color(0.68, 0.5, 0.3))
			_box(Vector3(0.12, 0.5, 0.12), Vector3(-0.2, 0.35, -0.4), Color(0.5, 0.35, 0.2))
			_box(Vector3(0.12, 0.5, 0.12), Vector3(0.2, 0.35, -0.4), Color(0.5, 0.35, 0.2))
			_box(Vector3(0.12, 0.5, 0.12), Vector3(-0.2, 0.35, 0.4), Color(0.5, 0.35, 0.2))
			_box(Vector3(0.12, 0.5, 0.12), Vector3(0.2, 0.35, 0.4), Color(0.5, 0.35, 0.2))
		"fish":
			radius = 1.4
			_sphere(0.4, Vector3(0, -0.15, 0), Color(0.35, 0.6, 0.85))
			_sphere(0.3, Vector3(0.6, -0.2, 0.4), Color(0.4, 0.65, 0.9))
			_sphere(0.28, Vector3(-0.55, -0.2, 0.3), Color(0.4, 0.65, 0.9))
		_:
			radius = 1.2
			_box(Vector3(1, 1, 1), Vector3(0, 0.5, 0), Color(0.5, 0.5, 0.5))

func take(n: float) -> void:
	amount = maxf(amount - n, 0.0)
	if body:
		body.scale = Vector3(1.0, 1.0, 1.0) * maxf(0.12, amount / maxf(max_amount, 1.0)) if kind in ["tree", "gold", "berry"] else Vector3.ONE

func is_empty() -> bool:
	return amount <= 0.05

func res_kind() -> String:
	match kind:
		"tree":
			return "wood"
		"gold":
			return "gold"
		"berry", "deer":
			return "food"
		"fish":
			return "food"
	return "food"

func display_name() -> String:
	match kind:
		"tree":
			return "Tree"
		"gold":
			return "Gold Mine"
		"berry":
			return "Berry Bush"
		"deer":
			return "Deer"
		"fish":
			return "Fish"
	return "Resource"

func _process(delta: float) -> void:
	if kind == "deer" or kind == "fish":
		anim_time += delta
		if body:
			body.position.y = absf(sin(anim_time * 2.2)) * 0.12
