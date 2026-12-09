class_name GameWorld
extends Node3D

# Terrain, water and the map's resource layout. All art is procedural.

const HALF_SIZE := 90.0
const MAP_SIZE := 180.0

var water_edge_x: float = 9999.0
var water_edge_z: float = 9999.0
var resource_nodes: Array = []
var settlements: Array = []
var rng := RandomNumberGenerator.new()
var map_name: String = "Arabia"
var seed_value: int = 0
var decor: Array = []

const WATER_MAPS := [
	"Islands", "Archipelago", "Team Migration", "River Nile", "Nile Shallows",
	"Marsh", "Watering Hole", "Yellow River", "Mediterranean", "Black Sea",
	"Anatolia", "Ghost Lake", "Vinlandsaga", "Savannah",
]

func _mat(c: Color, emis: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	if emis:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.5
	return m

func generate(p_seed: int, p_map: String, player_starts: Array) -> void:
	resource_nodes.clear()
	settlements.clear()
	decor.clear()
	seed_value = p_seed
	map_name = p_map
	rng.seed = p_seed
	if map_name in WATER_MAPS:
		water_edge_x = 52.0
	else:
		water_edge_x = 9999.0
	water_edge_z = 9999.0
	_build_terrain()
	_build_decor()
	for p in player_starts:
		add_start_resources(p)
	_scatter_wild()
	if water_edge_x < 900.0:
		_scatter_fish()

func is_water(p: Vector3) -> bool:
	if p.x > water_edge_x:
		return true
	if p.z > water_edge_z:
		return true
	return false

func clamp_to_map(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -HALF_SIZE + 3.0, HALF_SIZE - 3.0), p.y, clampf(p.z, -HALF_SIZE + 3.0, HALF_SIZE - 3.0))

func land_near(p: Vector3, dist: float = 10.0) -> Vector3:
	if not is_water(p):
		return p
	var test := p
	for i in range(12):
		test = clamp_to_map(test + Vector3(-4.0, 0, 0))
		if not is_water(test):
			return test
	return Vector3(-HALF_SIZE + 12.0, 0, p.z)

func _build_terrain() -> void:
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(MAP_SIZE + 20.0, MAP_SIZE + 20.0)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	ground.mesh = pm
	ground.material_override = _mat(Color(0.32, 0.45, 0.24))
	ground.name = "Ground"
	add_child(ground)
	# Map border
	var edge := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(MAP_SIZE + 20.0, 0.3, 0.6)
	edge.mesh = em
	edge.position = Vector3(0, -0.15, HALF_SIZE + 10.0)
	edge.material_override = _mat(Color(0.2, 0.18, 0.15))
	add_child(edge)
	if water_edge_x < 900.0:
		var water := MeshInstance3D.new()
		var wm := PlaneMesh.new()
		wm.size = Vector2(HALF_SIZE - water_edge_x + 10.0, MAP_SIZE + 20.0)
		water.mesh = wm
		water.position = Vector3(water_edge_x + (HALF_SIZE - water_edge_x + 10.0) * 0.5, -0.06, 0)
		var mat := _mat(Color(0.12, 0.32, 0.55), true)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.12, 0.34, 0.58, 0.86)
		mat.emission = Color(0.1, 0.25, 0.45)
		water.material_override = mat
		water.name = "Water"
		add_child(water)
		# Beach strip
		var beach := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.0, 0.2, MAP_SIZE)
		beach.mesh = bm
		beach.position = Vector3(water_edge_x - 1.5, 0.02, 0)
		beach.material_override = _mat(Color(0.72, 0.68, 0.45))
		add_child(beach)

func _build_decor() -> void:
	# Hill/cliff decoration scattered away from the starts. Non-blocking.
	for i in range(70):
		var p := _random_land()
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r := rng.randf_range(1.5, 3.4)
		sm.radius = r
		sm.height = r * 1.4
		sm.radial_segments = 8
		sm.rings = 5
		mi.mesh = sm
		mi.position = Vector3(p.x, r * 0.18, p.z)
		mi.material_override = _mat(Color(0.3, 0.36, 0.24))
		add_child(mi)
		decor.append(mi)
	for i in range(40):
		var p2 := _random_land()
		var mi2 := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var s := rng.randf_range(0.4, 1.1)
		bm.size = Vector3(s, s * 0.7, s)
		mi2.mesh = bm
		mi2.position = Vector3(p2.x, s * 0.3, p2.z)
		mi2.rotation.y = rng.randf_range(0.0, TAU)
		mi2.material_override = _mat(Color(0.42, 0.42, 0.44))
		add_child(mi2)
		decor.append(mi2)

func _random_land() -> Vector3:
	var p := Vector3.ZERO
	for i in range(30):
		p = Vector3(rng.randf_range(-HALF_SIZE + 8.0, HALF_SIZE - 8.0), 0, rng.randf_range(-HALF_SIZE + 8.0, HALF_SIZE - 8.0))
		if not is_water(p):
			return p
	return Vector3(-20, 0, -20)

func _new_node(kind: String, amount: float, pos: Vector3) -> ResourceNode:
	var n := ResourceNode.new()
	add_child(n)
	n.setup(kind, amount, pos)
	resource_nodes.append(n)
	return n

func add_resource_node(kind: String, pos: Vector3) -> ResourceNode:
	if kind == "deer" or kind == "berry":
		pos = land_near(pos, 4.0)
	return _new_node(kind, float(ResourceNode.YIELDS.get(kind, 100.0)), pos)

func add_start_resources(center: Vector3) -> void:
	var base := land_near(center, 4.0)
	# Forest patch
	for i in range(14):
		var a := TAU * float(i) / 14.0
		var d := rng.randf_range(6.0, 13.0)
		var p := base + Vector3(cos(a) * d, 0, sin(a) * d)
		if is_water(p):
			continue
		_new_node("tree", ResourceNode.YIELDS["tree"], p)
	# Gold mines
	for i in range(2):
		var gp := base + Vector3(rng.randf_range(-9.0, 9.0), 0, rng.randf_range(-9.0, 9.0) + (12.0 if i == 0 else -12.0))
		if is_water(gp):
			gp = base + Vector3(0, 0, -10.0)
		_new_node("gold", ResourceNode.YIELDS["gold"], gp)
	# Berry bushes
	for i in range(3):
		var bp := base + Vector3(rng.randf_range(-7.0, 7.0), 0, rng.randf_range(6.0, 12.0))
		if is_water(bp):
			bp = base + Vector3(0, 0, 8.0)
		_new_node("berry", ResourceNode.YIELDS["berry"], bp)
	# Deer herd
	for i in range(2):
		var dp := base + Vector3(rng.randf_range(-10.0, 10.0), 0, rng.randf_range(-14.0, -8.0))
		if is_water(dp):
			dp = base + Vector3(0, 0, -9.0)
		_new_node("deer", ResourceNode.YIELDS["deer"], dp)

func _scatter_wild() -> void:
	for i in range(60):
		var p := _random_land()
		_new_node("tree", ResourceNode.YIELDS["tree"], p)
	for i in range(12):
		var p2 := _random_land()
		_new_node("gold", ResourceNode.YIELDS["gold"], p2)
	for i in range(14):
		var p3 := _random_land()
		_new_node("berry", ResourceNode.YIELDS["berry"], p3)
	for i in range(6):
		var p4 := _random_land()
		_new_node("deer", ResourceNode.YIELDS["deer"], p4)

func _scatter_fish() -> void:
	for i in range(14):
		var x := rng.randf_range(water_edge_x + 4.0, HALF_SIZE - 6.0)
		var z := rng.randf_range(-HALF_SIZE + 10.0, HALF_SIZE - 10.0)
		_new_node("fish", ResourceNode.YIELDS["fish"], Vector3(x, 0, z))

func remove_node(n: ResourceNode) -> void:
	if resource_nodes.has(n):
		resource_nodes.erase(n)

func clear_all() -> void:
	for c in get_children():
		c.queue_free()
	resource_nodes.clear()
	settlements.clear()
	decor.clear()

func serializable() -> Dictionary:
	return {"seed": seed_value, "map": map_name, "water_edge_x": water_edge_x}
