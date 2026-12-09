class_name PowerEffect
extends Node3D

# Purely visual god-power effects. Gameplay (damage, spawns, buffs) is applied by main.gd
# when the power is used; this node only plays it out so the cast reads on screen.

var kind: String = "bolt"
var radius: float = 6.0
var duration: float = 1.4
var t: float = 0.0
var color: Color = Color(1, 1, 1)
var parts: Array = []
var main_ref: Node = null

func _mat(c: Color, emis: bool = true, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.roughness = 0.6
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emis:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.2
	return m

func _pulse(pos: Vector3, r: float, c: Color, flat: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	mi.mesh = mesh
	mi.position = pos
	if flat:
		mi.scale = Vector3(1.0, 0.12, 1.0)
	mi.material_override = _mat(c, true, 0.8)
	add_child(mi)
	parts.append(mi)
	return mi

func _column(pos: Vector3, r: float, h: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r * 0.7
	mesh.height = h
	mesh.radial_segments = 16
	mi.mesh = mesh
	mi.position = pos + Vector3(0, h * 0.5, 0)
	mi.material_override = _mat(c, true, 0.85)
	add_child(mi)
	parts.append(mi)
	return mi

func _ball(pos: Vector3, r: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(c, true)
	add_child(mi)
	parts.append(mi)
	return mi

func setup(p_kind: String, p_radius: float, p_color: Color, p_main: Node = null) -> void:
	kind = p_kind
	radius = p_radius
	color = p_color
	main_ref = p_main
	match kind:
		"bolt", "meteor", "wrath":
			_ball(Vector3(0, 14, 0), 1.5, color)
			duration = 0.9
		"implosion", "chaos", "earthquake":
			_pulse(Vector3.ZERO, radius * 0.7, color)
			_column(Vector3.ZERO, radius * 0.25, 6.0, color)
			duration = 1.3
		"tornado":
			for i in range(5):
				_column(Vector3(0, 0, 0), radius * (0.18 + 0.05 * float(i)), 2.0 + float(i) * 1.2, color)
			duration = 2.4
		"rain", "fertility", "frost", "fimbulwinter":
			_pulse(Vector3.ZERO, radius, color)
			duration = 2.0
		"ancestors", "great_hunt", "gates", "walking_woods", "restoration":
			_pulse(Vector3.ZERO, radius, color)
			duration = 1.6
		"forest":
			_pulse(Vector3.ZERO, radius, color)
			duration = 1.2
		"spy", "reveal", "teleport":
			_pulse(Vector3.ZERO, 3.0, color)
			duration = 1.0
		"deconstruct", "damage_building":
			_pulse(Vector3.ZERO, radius * 0.8, Color(0.9, 0.6, 0.2))
			duration = 1.5
		_:
			_pulse(Vector3.ZERO, radius, color)
			duration = 1.2

func _process(delta: float) -> void:
	t += delta
	var k: float = clampf(t / maxf(duration, 0.01), 0.0, 1.0)
	for i in range(parts.size()):
		var n := parts[i] as Node3D
		if n == null:
			continue
		match kind:
			"bolt", "meteor", "wrath":
				n.position.y = lerpf(14.0, 0.4, k)
				n.rotation.z += delta * 4.0
			"tornado":
				n.rotation.y += delta * (2.0 + float(i) * 0.7)
				n.position.x = sin(t * 3.0 + float(i)) * radius * 0.35
			"implosion", "chaos", "earthquake":
				n.scale = Vector3.ONE * (1.4 - k * 1.2)
			_:
				n.scale = Vector3.ONE * (0.6 + k * 1.2)
		if n is MeshInstance3D:
			var m := (n as MeshInstance3D).material_override as StandardMaterial3D
			if m:
				m.albedo_color.a = 1.0 - k
	if t >= duration:
		queue_free()
