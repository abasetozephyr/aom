class_name Projectile
extends Node3D

# Arrow, javelin, boulder or bolt visuals and travel for ranged attacks.

var target: Node3D = null
var target_pos: Vector3 = Vector3.ZERO
var damage: float = 5.0
var speed: float = 26.0
var attacker: Node3D = null
var main_ref: Node = null
var life: float = 6.0
var kind: String = "arrow"
var mesh: MeshInstance3D = null
var arc: float = 0.0
var shooter_player: int = -1

func setup(p_main: Node, p_attacker: Node3D, p_target: Node3D, p_pos: Vector3, p_damage: float, p_kind: String, p_speed: float) -> void:
	main_ref = p_main
	attacker = p_attacker
	shooter_player = int(p_attacker.get("player")) if p_attacker != null else -1
	target = p_target
	target_pos = p_pos
	damage = p_damage
	kind = p_kind
	speed = p_speed
	mesh = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.8
	match kind:
		"boulder":
			var sm := SphereMesh.new()
			sm.radius = 0.34
			sm.height = 0.68
			mesh.mesh = sm
			mat.albedo_color = Color(0.45, 0.42, 0.38)
			arc = 1.0
		"bolt":
			var bm := BoxMesh.new()
			bm.size = Vector3(0.1, 0.1, 1.1)
			mesh.mesh = bm
			mat.albedo_color = Color(1.0, 0.85, 0.4)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.8, 0.3)
			mat.emission_energy_multiplier = 1.4
		"javelin":
			var jm := BoxMesh.new()
			jm.size = Vector3(0.06, 0.06, 0.7)
			mesh.mesh = jm
			mat.albedo_color = Color(0.65, 0.5, 0.3)
		_:
			var am := BoxMesh.new()
			am.size = Vector3(0.05, 0.05, 0.65)
			mesh.mesh = am
			mat.albedo_color = Color(0.85, 0.8, 0.7)
	mesh.material_override = mat
	add_child(mesh)
	look_at(target_pos if target_pos != global_position else global_position + Vector3(0, 0, 1))

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var dest := target_pos
	if target != null and is_instance_valid(target):
		dest = target.global_position + Vector3(0, 0.9, 0)
	target_pos = dest
	var d := dest - global_position
	var dist := d.length()
	if dist < 0.6:
		if main_ref and main_ref.has_method("apply_projectile_hit"):
			main_ref.call("apply_projectile_hit", self)
		queue_free()
		return
	var step := d.normalized() * speed * delta
	global_position += step
	if arc > 0.0:
		global_position.y += sin(float(arc) * PI) * delta * 1.4
	if d.length() > 0.2:
		look_at(dest)
