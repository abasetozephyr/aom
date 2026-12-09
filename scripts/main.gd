extends Node3D

# AOM — single-player mythology RTS.
# Owns the match: players, selection and commands, economy, combat, ages and god
# powers, fog of war, AI, campaign flow, editor mode and save/load.
# All art is procedural; original game names are used for units, buildings and gods.

const FOG_CELL := 4.0
const CARRY_CAP := 10.0

var world: GameWorld = null
var hud: HUD = null
var camera: Camera3D = null
var editor: EditorMode = null

var units: Array = []
var buildings: Array = []
var projectiles: Array = []
var effects: Array = []
var flares: Array = []
var selection: Array = []
var players: Array = []
var ais: Array = []

var player_colors: Array = [
	Color(0.35, 0.55, 1.0), Color(1.0, 0.32, 0.28),
	Color(1.0, 0.85, 0.25), Color(0.65, 0.4, 0.95),
	Color(0.3, 0.9, 0.6), Color(0.95, 0.55, 0.2),
	Color(0.5, 0.85, 0.95), Color(0.95, 0.5, 0.7),
]

var cam_target: Vector3 = Vector3.ZERO
var cam_yaw: float = 0.0
var cam_distance: float = 34.0
var water_edge_x: float = 9999.0

var time: float = 0.0
var game_speed: float = 1.0
var paused: bool = false
var match_over: bool = false
var mode: String = "skirmish"
var settings: Dictionary = {}
var campaign_name: String = ""
var campaign_index: int = 0
var objectives: Array = []
var mission_win: String = "destroy"
var mission_time: float = 0.0
var mission_target: Vector3 = Vector3.ZERO

var dragging: bool = false
var drag_start: Vector2 = Vector2.ZERO
var drag_now: Vector2 = Vector2.ZERO
var placement_id: String = ""
var target_power: String = ""
var group_slots: Dictionary = {}
var last_click_time: float = 0.0
var last_click_id: String = ""

var fog_explored: Dictionary = {}
var fog_visible: Dictionary = {}
var fog_timer: float = 0.0

var cheat_reveal: bool = false
var cheat_hidden: bool = false
var cheat_build_mult: float = 1.0
var cheat_speed_mult: float = 1.0
var cheat_ai_handicap: float = 1.0
var cheat_food_mult: float = 1.0
var free_powers: bool = false

var stats: Dictionary = {"kills": 0, "losses": 0, "built": 0, "trained": 0, "gathered": 0.0}

func _ready() -> void:
	randomize()
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	light.light_energy = 1.15
	light.shadow_enabled = true
	add_child(light)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.66, 0.82)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.75, 0.82)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	camera = Camera3D.new()
	camera.fov = 52.0
	camera.near = 0.5
	camera.far = 600.0
	add_child(camera)
	world = GameWorld.new()
	world.name = "World"
	add_child(world)
	editor = EditorMode.new()
	editor.setup(self)
	hud = HUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(self)
	var s := {
		"map": "Arabia", "players": 2,
		"civs": ["greek", "egyptian"], "gods": ["Zeus", "Ra"],
		"teams": [0, 1], "pop_cap": 300,
		"seed": randi(), "difficulty": "Balanced", "mode": "Supremacy",
	}
	start_skirmish(s)

# --- Match setup -----------------------------------------------------------

func _reset_state() -> void:
	for u in units:
		if is_instance_valid(u):
			u.queue_free()
	for b in buildings:
		if is_instance_valid(b):
			b.queue_free()
	for p in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	for e in effects:
		if is_instance_valid(e):
			e.queue_free()
	units.clear()
	buildings.clear()
	projectiles.clear()
	effects.clear()
	flares.clear()
	selection.clear()
	players.clear()
	ais.clear()
	fog_explored.clear()
	fog_visible.clear()
	group_slots.clear()
	time = 0.0
	paused = false
	game_speed = 1.0
	match_over = false
	placement_id = ""
	target_power = ""
	cheat_reveal = false
	cheat_hidden = false
	cheat_build_mult = 1.0
	cheat_speed_mult = 1.0
	cheat_ai_handicap = 1.0
	cheat_food_mult = 1.0
	free_powers = false
	stats = {"kills": 0, "losses": 0, "built": 0, "trained": 0, "gathered": 0.0}

func start_skirmish(s: Dictionary) -> void:
	settings = s.duplicate(true)
	mode = "skirmish"
	campaign_name = ""
	campaign_index = 0
	mission_win = "destroy"
	mission_time = 0.0
	_reset_state()
	var count: int = int(s.get("players", 2))
	var civs: Array = s.get("civs", [])
	var gods: Array = s.get("gods", [])
	var teams: Array = s.get("teams", [])
	var starts := _start_positions(count)
	world.clear_all()
	world.generate(int(s.get("seed", randi())), str(s.get("map", "Arabia")), [])
	water_edge_x = world.water_edge_x
	for sp in starts:
		world.add_start_resources(sp)
	_create_players(count, civs, gods, teams)
	for i in range(count):
		_spawn_start_base(i, starts[i], true)
		if i > 0:
			var ai := AIController.new()
			ai.setup(self, i, str(s.get("difficulty", "Balanced")), starts[i])
			ais.append(ai)
	cam_target = starts[0]
	objectives = ["Gather resources and advance through the ages", "Destroy every enemy Town Center"]
	if hud:
		hud.set_objectives(objectives)
		hud.banner(str(s.get("mode", "Supremacy")), 3.0)
	_update_fog()

func start_mission(campaign: String, index: int) -> void:
	var m := CampaignData.mission(campaign, index)
	if m.is_empty():
		notify_player("No mission found")
		return
	mode = "campaign"
	campaign_name = campaign
	campaign_index = index
	mission_win = str(m.get("win", "destroy"))
	mission_time = 0.0
	settings = {"map": "Arabia", "players": 1 + int(m.get("enemies", 1)), "mode": "Campaign"}
	_reset_state()
	var count: int = 1 + int(m.get("enemies", 1))
	var civs: Array = [str(m.get("civ", "greek"))]
	var gods: Array = [str(m.get("god", "Zeus"))]
	var pool: Array = m.get("civ_pool", ["egyptian", "norse", "atlantean"])
	for i in range(1, count):
		civs.append(str(pool[(index + i) % pool.size()]))
		gods.append(str(GameData.civs()[str(civs[i])]["major_gods"][(index + i) % 3]))
	var starts := _start_positions(count)
	world.clear_all()
	world.generate(int(index * 7919 + 13), str(m.get("map", "Arabia")), [])
	water_edge_x = world.water_edge_x
	for sp in starts:
		world.add_start_resources(sp)
	_create_players(count, civs, gods, [])
	var home := starts[0]
	_spawn_start_base(0, home, false)
	for uid in m.get("start_units", []):
		var key := str(uid)
		if key == "villager":
			key = _villager_key(str(civs[0]))
		spawn_unit(0, key, home + Vector3(randf_range(-6.0, 6.0), 0, randf_range(4.0, 9.0)))
	players[0]["res"] = (m.get("start_res", {}) as Dictionary).duplicate()
	for i in range(1, count):
		_spawn_start_base(i, starts[i], true)
		var ai := AIController.new()
		ai.setup(self, i, "Aggressive", starts[i])
		ais.append(ai)
	mission_target = starts[1] if count > 1 else home
	cam_target = home
	objectives = (m.get("objectives", []) as Array).duplicate()
	if hud:
		hud.set_objectives(objectives)
		hud.banner(str(m.get("name", "Mission")), 4.0)
		hud.show_cinematic(m.get("intro", []))
	_update_fog()
	SaveSystem.autosave_campaign(self, campaign, index)

func _start_positions(count: int) -> Array:
	var out: Array = []
	var radius := 58.0
	for i in range(count):
		var a: float = TAU * float(i) / maxf(float(count), 1.0) + PI * 0.25
		var p := Vector3(cos(a) * radius, 0, sin(a) * radius)
		if world.water_edge_x < 900.0 and p.x > world.water_edge_x - 16.0:
			p.x = world.water_edge_x - 18.0
		p = world.clamp_to_map(p)
		out.append(p)
	return out

func _create_players(count: int, civs: Array, gods: Array, teams: Array) -> void:
	var civ_names: Array = ["greek", "egyptian", "norse", "atlantean"]
	for i in range(count):
		var civ := "greek"
		if i < civs.size() and str(civs[i]) != "":
			civ = str(civs[i])
		else:
			civ = str(civ_names[i % civ_names.size()])
		var god := str(GameData.civs()[civ]["major_gods"][0])
		if i < gods.size() and str(gods[i]) != "":
			god = str(gods[i])
		var team := i
		if i < teams.size():
			team = int(teams[i])
		players.append({
			"id": i,
			"name": "You" if i == 0 else "%s AI %d" % [str(civ).capitalize(), i],
			"civ": civ, "team": team, "human": i == 0,
			"color": player_colors[i % player_colors.size()],
			"age": 0, "major": god, "minor": [], "myth_units": [], "god_techs": [],
			"powers": [], "researched": [],
			"res": {"food": 300.0, "wood": 300.0, "gold": 200.0, "favor": 5.0},
			"alive": true, "resign": false,
		})

func _spawn_start_base(p: int, pos: Vector3, with_units: bool) -> void:
	spawn_building(p, "town_center", pos, 1.0)
	if not with_units:
		return
	var civ := str(players[p]["civ"])
	for i in range(3):
		spawn_unit(p, _villager_key(civ), pos + Vector3(-3.0 + float(i) * 2.5, 0, 5.0))
	spawn_unit(p, _scout_key(civ), pos + Vector3(4.0, 0, 4.0))
	# Starting house so the first batch of villagers has room
	spawn_building(p, "house", pos + Vector3(-7.0, 0, -3.0), 1.0)

func _villager_key(civ: String) -> String:
	match civ:
		"egyptian":
			return "villager_egyptian"
		"norse":
			return "villager_norse"
		"atlantean":
			return "citizen"
	return "villager_greek"

func _scout_key(civ: String) -> String:
	match civ:
		"egyptian":
			return "slinger"
		"norse":
			return "raiding_cavalry"
		"atlantean":
			return "kataskopos"
	return "prodromos"

# --- Spawning -------------------------------------------------------------

func spawn_unit(p: int, id: String, pos: Vector3) -> UnitEntity:
	var table := GameData.units()
	if not table.has(id):
		return null
	var u := UnitEntity.new()
	add_child(u)
	var col := Color(0.75, 0.75, 0.75)
	if p >= 0 and p < players.size():
		col = players[p]["color"]
	u.setup(table[id], p, col, world.clamp_to_map(pos))
	units.append(u)
	u.set_carry("", 0.0)
	return u

func spawn_building(p: int, id: String, pos: Vector3, instant_ratio: float = 0.0) -> BuildingEntity:
	var table := GameData.buildings()
	if not table.has(id):
		return null
	var b := BuildingEntity.new()
	add_child(b)
	var col := Color(0.75, 0.75, 0.75)
	if p >= 0 and p < players.size():
		col = players[p]["color"]
	b.setup(table[id], id, p, col, world.clamp_to_map(pos))
	buildings.append(b)
	if instant_ratio > 0.0:
		b.set_built_ratio(clampf(instant_ratio, 0.0, 1.0))
	if p >= 0 and p < players.size():
		b.set_age_stage(int(players[p]["age"]))
	stats["built"] = int(stats.get("built", 0)) + 1
	return b

# --- Players and economy ---------------------------------------------------

func age_of(p: int) -> int:
	if p >= 0 and p < players.size():
		return int(players[p]["age"])
	return 0

func pop_used(p: int) -> int:
	var used := 0
	for u in units:
		var ue := u as UnitEntity
		if ue == null or ue.is_dying or ue.player != p:
			continue
		used += int(ue.data.get("pop", 1))
	return used

func pop_cap(p: int) -> int:
	var cap := 0
	for b in buildings:
		var be := b as BuildingEntity
		if be == null or be.player != p or be.is_rubble:
			continue
		if be.built_ratio < 0.999:
			continue
		cap += int(float(be.data.get("pop", 0)))
	var limit: int = int(settings.get("pop_cap", 300))
	return mini(cap, limit)

func add_res(p: int, kind: String, amount: float) -> void:
	if p < 0 or p >= players.size():
		return
	var res: Dictionary = players[p]["res"]
	res[kind] = maxf(float(res.get(kind, 0.0)) + amount, 0.0)

func can_afford(p: int, cost: Dictionary) -> bool:
	if p < 0 or p >= players.size():
		return false
	var res: Dictionary = players[p]["res"]
	for k in cost.keys():
		if float(res.get(k, 0.0)) + 0.001 < float(cost[k]):
			return false
	return true

func pay(p: int, cost: Dictionary) -> bool:
	if not can_afford(p, cost):
		return false
	for k in cost.keys():
		add_res(p, k, -float(cost[k]))
	return true

func refund(p: int, cost: Dictionary) -> void:
	for k in cost.keys():
		add_res(p, k, float(cost[k]) * 0.75)

func buildings_of_player(p: int) -> Array:
	var out: Array = []
	for b in buildings:
		var be := b as BuildingEntity
		if be and !be.is_rubble and be.player == p:
			out.append(be)
	return out

func buildings_of(p: int, id: String) -> Array:
	var out: Array = []
	for b in buildings_of_player(p):
		if b.building_id == id:
			out.append(b)
	return out

func count_buildings(p: int, id: String) -> int:
	return buildings_of(p, id).size()

func units_of_player(p: int) -> Array:
	var out: Array = []
	for u in units:
		var ue := u as UnitEntity
		if ue and not ue.is_dying and ue.player == p:
			out.append(ue)
	return out

func count_units(p: int, cat: String) -> int:
	var n := 0
	for u in units_of_player(p):
		if cat == "" or str(u.data.get("cat", "")) == cat:
			n += 1
	return n

func army_of(p: int) -> Array:
	var out: Array = []
	for u in units_of_player(p):
		var cat := str(u.data.get("cat", ""))
		if cat in ["infantry", "archer", "cavalry", "siege", "myth", "hero", "ship"]:
			out.append(u)
	return out

func idle_villagers(p: int) -> Array:
	var out: Array = []
	for u in units_of_player(p):
		if bool(u.data.get("villager", false)) and u.state != "gather" and u.state != "return" and u.state != "build":
			out.append(u)
	return out

func villager_id(p: int) -> String:
	if p >= 0 and p < players.size():
		return _villager_key(str(players[p]["civ"]))
	return "villager_greek"

func military_building_id(p: int) -> String:
	var civ := str(players[p]["civ"]) if p >= 0 and p < players.size() else "greek"
	if civ == "norse":
		return "barracks"
	if civ == "atlantean":
		return "barracks"
	return "barracks"

# --- Roster ---------------------------------------------------------------

func units_for_building(b: BuildingEntity, p: int) -> Array:
	var civ := "greek"
	if p >= 0 and p < players.size():
		civ = str(players[p]["civ"])
	var out: Array = []
	var bid := b.building_id
	for key in GameData.units().keys():
		var d: Dictionary = GameData.units()[key]
		if str(d.get("civ", "")) != civ:
			continue
		if not _can_train_here(bid, d, p):
			continue
		out.append(d)
	# Egyptian Priests and Pharaoh from the Town Center
	if bid == "town_center" and civ == "egyptian":
		out.append(GameData.units()["priest"])
		out.append(GameData.units()["pharaoh"])
	return out

func _can_train_here(bid: String, d: Dictionary, p: int) -> bool:
	var cat := str(d.get("cat", ""))
	if bool(d.get("ship", false)):
		return bid == "dock"
	if bool(d.get("villager", false)):
		return bid == "town_center"
	if bool(d.get("myth", false)):
		var unlocked: Array = players[p]["myth_units"] if p >= 0 and p < players.size() else []
		return bid == "temple" and unlocked.has(str(d.get("id", "")))
	if bool(d.get("hero", false)):
		return bid == "town_center" or bid == "fortress" or bid == "lighthouse" or bid == "mirror_tower"
	match cat:
		"infantry", "archer":
			if bid == "barracks" or bid == "longhouse":
				return true
			return bid == "archery" and cat == "archer"
		"cavalry":
			return bid == "stable" or bid == "longhouse"
		"siege":
			return bid == "siege_workshop"
	return false

func techs_for_building(b: BuildingEntity, p: int) -> Array:
	var bid := b.building_id
	var out: Array = []
	var have: Array = players[p]["researched"] if p >= 0 and p < players.size() else []
	var god_techs: Array = players[p]["god_techs"] if p >= 0 and p < players.size() else []
	for t in GameData.techs():
		var td: Dictionary = t
		var tid := str(td.get("id", ""))
		if have.has(tid):
			continue
		var ok := false
		match bid:
			"market", "granary":
				ok = tid in ["hand_axe", "pick_axe", "husbandry", "plow", "bow_saw"]
			"armory":
				ok = tid in ["bronze_armor", "iron_mail", "heroic_fleet"]
			"temple":
				ok = god_techs.has(tid) or tid in ["beast_slayer", "hands_of_pharaoh"]
			"fortress":
				ok = tid == "secrets_titans"
			"town_center":
				ok = tid == "hands_of_pharaoh" and str(players[p]["civ"]) == "egyptian" if p >= 0 and p < players.size() else false
		if ok:
			out.append(td)
	return out

func queue_train(b: BuildingEntity, unit_id: String) -> bool:
	if b == null or b.is_rubble or b.built_ratio < 0.999:
		return false
	if mode == "editor":
		return false
	var table := GameData.units()
	if not table.has(unit_id):
		return false
	var d: Dictionary = table[unit_id]
	var p := b.player
	if not can_afford(p, d.get("cost", {})):
		notify_player("Not enough resources")
		return false
	var pop: int = int(d.get("pop", 1))
	if pop_used(p) + pop > pop_cap(p):
		notify_player("You must build more houses")
		return false
	if b.queue.size() >= 8:
		return false
	pay(p, d.get("cost", {}))
	b.queue.append({
		"type": "unit", "id": unit_id,
		"time": float(d.get("train", 12.0)) / maxf(float(players[p]["age"]) * 0.1 + 1.0, 1.0),
	})
	if b.player == 0 and b.queue.size() == 1:
		b.queue_progress = 0.0
	return true

func cancel_queue(b: BuildingEntity, index: int) -> void:
	if b == null or index < 0 or index >= b.queue.size():
		return
	var item: Dictionary = b.queue[index]
	b.queue.remove_at(index)
	if str(item.get("type", "")) == "unit":
		var d: Dictionary = GameData.units().get(str(item.get("id", "")), {})
		refund(b.player, d.get("cost", {}))

func research_tech(b: BuildingEntity, tech_id: String) -> bool:
	if b == null or b.is_rubble or b.built_ratio < 0.999:
		return false
	var p := b.player
	for t in GameData.techs():
		var td: Dictionary = t
		if str(td.get("id", "")) != tech_id:
			continue
		if custom_researched(p, tech_id) or b.queue.size() >= 8:
			return false
		if not can_afford(p, td.get("cost", {})):
			notify_player("Not enough resources")
			return false
		pay(p, td.get("cost", {}))
		b.queue.append({"type": "tech", "id": tech_id, "time": 14.0})
		return true
	return false

func custom_researched(p: int, tech_id: String) -> bool:
	if p < 0 or p >= players.size():
		return false
	var have: Array = players[p]["researched"]
	return have.has(tech_id)

func research_tech_for(p: int, tech_id: String) -> void:
	if p < 0 or p >= players.size():
		return
	var have: Array = players[p]["researched"]
	if not have.has(tech_id):
		have.append(tech_id)

# --- Ages and gods --------------------------------------------------------

func age_up_cost(p: int) -> Dictionary:
	var ages := GameData.ages()
	var next: int = mini(age_of(p) + 1, ages.size() - 1)
	return (ages[next] as Dictionary).get("cost", {})

func advance_age() -> void:
	if match_over or mode == "editor":
		return
	var p := 0
	if age_of(p) >= 3:
		notify_player("You are already in the Mythic Age")
		return
	if not can_afford(p, age_up_cost(p)):
		notify_player("Not enough resources to advance")
		return
	pay(p, age_up_cost(p))
	players[p]["age"] = age_of(p) + 1
	for b in buildings_of_player(p):
		b.set_age_stage(int(players[p]["age"]))
	notify_player("Advanced to the %s" % GameData.ages()[int(players[p]["age"])]["name"])
	if hud:
		hud.open_god_choice(god_choices(p))

func advance_age_for_ai(p: int) -> void:
	if p <= 0 or p >= players.size():
		return
	if age_of(p) >= 3:
		return
	if not can_afford(p, age_up_cost(p)):
		return
	pay(p, age_up_cost(p))
	players[p]["age"] = age_of(p) + 1
	var opts := god_choices(p)
	if opts.size() > 0:
		_apply_god(p, str((opts[0] as Dictionary).get("name", "")))
	for b in buildings_of_player(p):
		b.set_age_stage(int(players[p]["age"]))

func god_choices(p: int) -> Array:
	if p < 0 or p >= players.size():
		return []
	var civ := str(players[p]["civ"])
	var chosen: Array = players[p]["minor"]
	var age: int = int(players[p]["age"])
	var pool: Array = []
	for e in GameData.all_minor_gods():
		var d: Dictionary = e
		if str(d.get("civ", "")) != civ:
			continue
		if chosen.has(str(d.get("name", ""))):
			continue
		pool.append(d)
	if pool.is_empty():
		return []
	var out: Array = []
	var start: int = (age * 2) % pool.size()
	for i in range(mini(2, pool.size())):
		var d2: Dictionary = pool[(start + i) % pool.size()]
		var power := str(d2.get("power", ""))
		var power_name := str(GameData.powers().get(power, {}).get("name", power))
		out.append({
			"name": str(d2.get("name", "")),
			"power": power,
			"desc": "Worship %s for %s" % [str(d2.get("name", "")), power_name],
		})
	return out

func choose_god(god_name: String) -> void:
	_apply_god(0, god_name)
	if hud:
		hud.close_god_choice()

func _apply_god(p: int, god_name: String) -> void:
	if p < 0 or p >= players.size() or god_name == "":
		return
	var minor: Array = players[p]["minor"]
	if minor.has(god_name):
		return
	minor.append(god_name)
	var entry: Dictionary = {}
	for e in GameData.all_minor_gods():
		var d: Dictionary = e
		if str(d.get("name", "")) == god_name:
			entry = d
			break
	if entry.is_empty():
		return
	var power := str(entry.get("power", ""))
	var powers: Array = players[p]["powers"]
	if power != "" and GameData.powers().has(power) and not powers.has(power):
		powers.append(power)
	var myth := str(entry.get("myth", ""))
	if myth != "":
		var mu: Array = players[p]["myth_units"]
		if not mu.has(myth):
			mu.append(myth)
	var tid := str(entry.get("tech", ""))
	if tid != "" and _tech_exists(tid):
		var gt: Array = players[p]["god_techs"]
		if not gt.has(tid):
			gt.append(tid)
	notify_player("%s joins your pantheon" % god_name)
	if p == 0:
		var pname := str(GameData.powers().get(power, {}).get("name", power))
		notify_player("New god power: %s" % pname)

func _tech_exists(tech_id: String) -> bool:
	for t in GameData.techs():
		if str((t as Dictionary).get("id", "")) == tech_id:
			return true
	return false

func active_powers(p: int) -> Array:
	var out: Array = []
	if p < 0 or p >= players.size():
		return out
	for id in players[p]["powers"]:
		out.append({"id": str(id), "name": str(GameData.powers().get(str(id), {}).get("name", str(id)))})
	return out

func use_power(power_id: String) -> void:
	if match_over:
		return
	var p := 0
	var powers: Array = players[p]["powers"]
	if not powers.has(power_id) and not free_powers:
		return
	if age_of(p) < 1:
		notify_player("You need to advance an age first")
		return
	target_power = power_id
	if hud:
		hud.set_placement_hint("Select a target for %s — right click to cancel" % str(GameData.powers()[power_id]["name"]))

func _cast_power_here(pos: Vector3) -> void:
	var power_id := target_power
	target_power = ""
	if hud:
		hud.set_placement_hint("")
	var p := 0
	if power_id == "":
		return
	if not free_powers:
		var powers: Array = players[p]["powers"]
		if not powers.has(power_id):
			return
		powers.erase(power_id)
	_cast_power(power_id, pos, p)

func _cast_power(power_id: String, pos: Vector3, caster: int) -> void:
	var info: Dictionary = GameData.powers().get(power_id, {})
	if info.is_empty():
		return
	var type := str(info.get("type", "damage"))
	var amount := float(info.get("amount", 0.0))
	var radius := float(info.get("radius", 6.0))
	var eff := PowerEffect.new()
	add_child(eff)
	eff.setup(type, radius, _power_color(power_id), self)
	eff.global_position = pos
	effects.append(eff)
	match type:
		"damage":
			_damage_area(pos, radius, amount, caster)
		"damage_building":
			for b in buildings:
				var be := b as BuildingEntity
				if be == null or be.is_rubble or be.player == caster or be.player < 0:
					continue
				if be.global_position.distance_to(pos) <= radius:
					be.hp -= amount
					be.set_hp_ratio(be.hp / maxf(be.max_hp, 1.0))
					if be.hp <= 0.0:
						_destroy_building(be, caster)
		"spawn":
			var uid := str(info.get("unit", "shade"))
			var count := int(info.get("count", 4))
			for i in range(count):
				var a := TAU * float(i) / maxf(float(count), 1.0)
				spawn_unit(caster, uid, pos + Vector3(cos(a) * 3.0, 0, sin(a) * 3.0))
		"economy":
			add_res(caster, "food", amount)
			add_res(caster, "wood", amount * 0.5)
			add_res(caster, "gold", amount * 0.3)
		"freeze_economy":
			for pl in range(players.size()):
				if pl != caster:
					players[pl]["frozen"] = 20.0
		"reveal":
			cheat_hidden = false
			cheat_reveal = true
			_reveal_all(caster)
		"teleport_network":
			for u in units_of_player(caster):
				u.global_position = pos
		"teleport":
			for u in units_of_player(caster):
				u.global_position = pos
		"heal":
			for u in units_of_player(caster):
				if u.global_position.distance_to(pos) <= radius * 2.0:
					u.hp = minf(u.max_hp, u.hp + amount)
					u.set_hp_ratio(u.hp / maxf(u.max_hp, 1.0))
			for b in buildings_of_player(caster):
				if b.global_position.distance_to(pos) <= radius * 2.0:
					b.hp = minf(b.max_hp, b.hp + amount * 4.0)
		"tornado":
			_tornado(pos, radius, amount, caster)
		"freeze":
			for u in units:
				var ue := u as UnitEntity
				if ue and ue.player != caster and ue.global_position.distance_to(pos) <= radius:
					ue.state = "idle"
					ue.target_unit = null
					ue.paused_for = amount
		"buff_armor":
			for u in units_of_player(caster):
				if u.global_position.distance_to(pos) <= radius:
					u.hp = minf(u.max_hp, u.hp + 20.0)
					u.data["armor_buff"] = 1.0
		"forest":
			for i in range(26):
				var a := randf() * TAU
				var d := randf() * radius
				var p2 := pos + Vector3(cos(a) * d, 0, sin(a) * d)
				if not world.is_water(p2):
					world.add_resource_node("tree", p2)
		_:
			pass
	notify_player("Power unleashed: %s" % str(info.get("name", power_id)))

func _power_color(power_id: String) -> Color:
	match power_id:
		"bolt", "meteor", "wrath":
			return Color(1.0, 0.85, 0.35)
		"implosion", "chaos":
			return Color(0.75, 0.35, 0.95)
		"tornado":
			return Color(0.7, 0.85, 1.0)
		"rain", "fertility", "restoration":
			return Color(0.4, 0.9, 0.5)
		"frost", "fimbulwinter":
			return Color(0.6, 0.85, 1.0)
		"gates", "ancestors", "underworld":
			return Color(0.55, 0.3, 0.7)
		"great_hunt", "walking_woods":
			return Color(0.55, 0.75, 0.4)
	return Color(1.0, 0.9, 0.6)

func _damage_area(pos: Vector3, radius: float, amount: float, caster: int) -> void:
	for u in units:
		var ue := u as UnitEntity
		if ue == null or ue.is_dying or ue.player == caster or ue.player < 0:
			continue
		var d := ue.global_position.distance_to(pos)
		if d <= radius:
			ue.hp -= amount * (1.2 - 0.5 * (d / maxf(radius, 1.0)))
			ue.set_hp_ratio(ue.hp / maxf(ue.max_hp, 1.0))
			if ue.hp <= 0.0:
				_kill_unit(ue, caster)

func _tornado(pos: Vector3, radius: float, amount: float, caster: int) -> void:
	for i in range(4):
		var p := pos + Vector3(randf_range(-radius, radius), 0, randf_range(-radius, radius))
		_damage_area(p, radius * 0.6, amount, caster)

func _reveal_all(caster: int) -> void:
	for x in range(-45, 46):
		for z in range(-45, 46):
			fog_explored[Vector2i(x, z)] = true

# --- Selection and commands ------------------------------------------------

func selected_units() -> Array:
	var out: Array = []
	for e in selection:
		var u := e as UnitEntity
		if u:
			out.append(u)
	return out

func selected_buildings() -> Array:
	var out: Array = []
	for e in selection:
		var b := e as BuildingEntity
		if b:
			out.append(b)
	return out

func set_selection(arr: Array) -> void:
	for e in selection:
		if is_instance_valid(e):
			if e is UnitEntity:
				(e as UnitEntity).set_selected(false, true)
			elif e is BuildingEntity:
				(e as BuildingEntity).set_selected(false, true)
	selection.clear()
	for e in arr:
		if is_instance_valid(e):
			selection.append(e)
			if e is UnitEntity:
				(e as UnitEntity).set_selected(true, true)
			elif e is BuildingEntity:
				(e as BuildingEntity).set_selected(true, true)
	if hud:
		hud.on_selection_changed()

func _pick_at(screen_pos: Vector2) -> Node3D:
	var best: Node3D = null
	var best_d := 26.0
	for u in units:
		var ue := u as UnitEntity
		if ue == null or ue.is_dying or ue.player != 0:
			continue
		if not is_visible(ue.global_position):
			continue
		var sp := camera.unproject_position(ue.global_position + Vector3(0, 1.0, 0))
		var d := sp.distance_to(screen_pos)
		if d < best_d:
			best_d = d
			best = ue
	for b in buildings:
		var be := b as BuildingEntity
		if be == null or be.player != 0:
			continue
		var sp2 := camera.unproject_position(be.global_position)
		var d2 := sp2.distance_to(screen_pos)
		if d2 < best_d:
			best_d = d2
			best = be
	return best

func _finish_selection() -> void:
	var rect := Rect2(drag_start, drag_now - drag_start).abs()
	var additive := Input.is_key_pressed(KEY_SHIFT)
	if rect.size.x < 8.0 and rect.size.y < 8.0:
		var pick := _pick_at(drag_now)
		if pick == null:
			if not additive:
				set_selection([])
			return
		# Double click selects every unit of the same type on screen
		var now := Time.get_ticks_msec() / 1000.0
		var pid := str(pick.get_instance_id())
		if pick is UnitEntity:
			pid = str((pick as UnitEntity).data.get("id", ""))
		if pick is UnitEntity and now - last_click_time < 0.4 and pid == last_click_id:
			var arr: Array = []
			var uid := str((pick as UnitEntity).data.get("id", ""))
			for u in units_of_player(0):
				if str(u.data.get("id", "")) == uid:
					arr.append(u)
			set_selection(arr)
			last_click_time = 0.0
			return
		last_click_time = now
		last_click_id = pid
		var arr2: Array = []
		if additive:
			arr2 = selection.duplicate()
			if arr2.has(pick):
				arr2.erase(pick)
			else:
				arr2.append(pick)
		else:
			arr2.append(pick)
		set_selection(arr2)
		return
	var picked: Array = []
	if additive:
		picked = selection.duplicate()
	for u in units_of_player(0):
		var sp := camera.unproject_position(u.global_position + Vector3(0, 1.0, 0))
		if rect.has_point(sp):
			if not picked.has(u):
				picked.append(u)
	if picked.is_empty():
		for b in buildings_of_player(0):
			var sp2 := camera.unproject_position(b.global_position)
			if rect.has_point(sp2):
				picked.append(b)
	set_selection(picked)

func _right_click(world_pos: Vector3) -> void:
	if selection.is_empty():
		return
	var tu := _enemy_unit_at(world_pos)
	var tb := _building_at(world_pos)
	var tn := _resource_at(world_pos)
	for e in selection:
		var u := e as UnitEntity
		if u:
			_command_unit(u, tu, tb, tn, world_pos)
		elif e is BuildingEntity:
			var b := e as BuildingEntity
			if b.player == 0:
				b.rally_point = world_pos
				b.has_rally = true
				flares.append({"pos": world_pos, "t": 3.0})

func _command_unit(u: UnitEntity, tu: UnitEntity, tb: BuildingEntity, tn: ResourceNode, pos: Vector3) -> void:
	if u.player != 0:
		return
	var is_villager: bool = bool(u.data.get("villager", false))
	var is_priest: bool = bool(u.data.get("priest", false))
	if tu != null and tu.player != u.player:
		u.state = "attack"
		u.target_unit = tu
		u.target_node = null
		return
	if tu != null and is_priest:
		u.state = "convert"
		u.target_unit = tu
		return
	if is_villager and tn != null:
		assign_gather(u, tn)
		return
	if is_villager and tb != null and tb.player == u.player and tb.built_ratio < 0.999:
		u.state = "build"
		u.target_node = tb
		u.target_unit = null
		return
	if is_villager and tb != null and tb.player == u.player and tb.hp < tb.max_hp:
		u.state = "build"
		u.target_node = tb
		u.target_unit = null
		return
	if tb != null and tb.player != u.player and tb.player >= 0:
		u.state = "attack"
		u.target_node = tb
		u.target_unit = null
		return
	u.state = "move"
	u.target_pos = world.clamp_to_map(pos)
	u.target_unit = null
	u.target_node = null
	u.home = null

func assign_gather(u: UnitEntity, node: ResourceNode) -> void:
	u.state = "gather"
	u.target_node = node
	u.target_unit = null
	if not node.gatherers.has(u):
		node.gatherers.append(u)

func stop_selected() -> void:
	for u in selected_units():
		u.state = "idle"
		u.target_unit = null
		u.target_node = null
		u.is_moving = false

func delete_selected() -> void:
	for u in selected_units():
		if u.player == 0 and not u.is_dying:
			_kill_unit(u, -1)
	for b in selected_buildings():
		if b.player == 0 and not b.is_rubble:
			b.hp = 0.0
			_destroy_building(b, -1)
	set_selection([])

func cycle_idle_villager() -> void:
	var idle := idle_villagers(0)
	if idle.is_empty():
		notify_player("No idle villagers")
		return
	var u: UnitEntity = idle[0]
	set_selection([u])
	cam_target = u.global_position

# --- Main loop ------------------------------------------------------------

func _process(delta: float) -> void:
	var dt: float = delta * game_speed
	if not paused and not match_over and dt > 0.0:
		time += dt
		for u in units:
			var ue := u as UnitEntity
			if ue:
				_update_unit(ue, dt)
		for b in buildings:
			var be := b as BuildingEntity
			if be:
				_update_building(be, dt)
		for ai in ais:
			(ai as AIController).update(dt)
		_update_flares(dt)
		_prune()
		_economy_tick(dt)
		fog_timer -= dt
		if fog_timer <= 0.0:
			fog_timer = 0.35
			_update_fog()
		if mission_win == "survive" and mode == "campaign":
			mission_time += dt
		_check_victory()
	_update_camera(delta)
	if hud:
		hud.refresh()

func _prune() -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		if not is_instance_valid(projectiles[i]):
			projectiles.remove_at(i)
	for i in range(effects.size() - 1, -1, -1):
		if not is_instance_valid(effects[i]):
			effects.remove_at(i)
	for i in range(units.size() - 1, -1, -1):
		if not is_instance_valid(units[i]):
			units.remove_at(i)
	for i in range(buildings.size() - 1, -1, -1):
		if not is_instance_valid(buildings[i]):
			buildings.remove_at(i)
	for i in range(selection.size() - 1, -1, -1):
		if not is_instance_valid(selection[i]):
			selection.remove_at(i)
	if world:
		for i in range(world.resource_nodes.size() - 1, -1, -1):
			if not is_instance_valid(world.resource_nodes[i]):
				world.resource_nodes.remove_at(i)

func _update_flares(delta: float) -> void:
	for i in range(flares.size() - 1, -1, -1):
		var f: Dictionary = flares[i]
		var t := float(f.get("t", 3.0)) - delta
		if t <= 0.0:
			flares.remove_at(i)
		else:
			f["t"] = t

func _economy_tick(delta: float) -> void:
	for p in range(players.size()):
		var pd: Dictionary = players[p]
		if not bool(pd.get("alive", true)):
			continue
		var civ := str(pd["civ"])
		match civ:
			"greek":
				if count_buildings(p, "temple") > 0:
					add_res(p, "favor", 0.55 * delta)
			"egyptian":
				var monuments := count_buildings(p, "monument")
				add_res(p, "favor", 0.35 * delta * float(monuments))
			"atlantean":
				var tcs := count_buildings(p, "town_center")
				add_res(p, "favor", 0.25 * delta * float(tcs))
			"norse":
				pass
		if bool(pd.get("frozen", false)):
			pd["frozen"] = maxf(float(pd.get("frozen", 0.0)) - delta, 0.0)

func _update_camera(delta: float) -> void:
	var move := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		move.z -= 1.0
	if Input.is_key_pressed(KEY_S):
		move.z += 1.0
	if Input.is_key_pressed(KEY_A):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		move.x += 1.0
	var vp := get_viewport()
	if vp:
		var mp := vp.get_mouse_position()
		var vp_size := vp.get_visible_rect().size
		if mp.x < 12.0:
			move.x -= 1.0
		elif mp.x > vp_size.x - 12.0:
			move.x += 1.0
		if mp.y < 12.0:
			move.z -= 1.0
		elif mp.y > vp_size.y - 12.0:
			move.z += 1.0
	if Input.is_key_pressed(KEY_Q):
		cam_yaw -= delta * 1.8
	if Input.is_key_pressed(KEY_E):
		cam_yaw += delta * 1.8
	if cam_yaw > PI:
		cam_yaw -= TAU
	if cam_yaw < -PI:
		cam_yaw += TAU
	if move != Vector3.ZERO:
		var dir := move.normalized().rotated(Vector3.UP, cam_yaw)
		cam_target += dir * (34.0 + cam_distance) * delta
	cam_target.x = clampf(cam_target.x, -78.0, 78.0)
	cam_target.z = clampf(cam_target.z, -78.0, 78.0)
	var h := cam_distance * 1.1
	var offset := Vector3(0.0, 0.0, cam_distance)
	offset = offset.rotated(Vector3.UP, cam_yaw)
	camera.global_position = cam_target + offset + Vector3(0.0, h, 0.0)
	camera.look_at(cam_target, Vector3.UP)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cam_distance = clampf(cam_distance - 3.0, 14.0, 60.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cam_distance = clampf(cam_distance + 3.0, 14.0, 60.0)
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		_handle_key(key)

func _handle_key(k: InputEventKey) -> void:
	if hud and hud.is_chat_open():
		return
	match k.keycode:
		KEY_ESCAPE:
			if placement_id != "":
				placement_id = ""
				hud.set_placement_hint("")
			elif target_power != "":
				target_power = ""
				hud.set_placement_hint("")
			elif hud:
				hud.toggle_menu()
		KEY_F1:
			if k.shift_pressed:
				hud.toggle_help()
			else:
				hud.toggle_help()
		KEY_F2:
			hud.toggle_improvements()
		KEY_F3:
			hud.toggle_status()
		KEY_F4:
			hud.toggle_score()
		KEY_F5:
			hud.toggle_civ_chart()
		KEY_F8:
			save_slot("quicksave")
		KEY_F9:
			load_slot("quicksave")
		KEY_ENTER, KEY_KP_ENTER:
			hud.chat_open()
		KEY_P:
			toggle_pause()
		KEY_PERIOD:
			cycle_idle_villager()
		KEY_DELETE:
			delete_selected()
		KEY_S:
			if not k.shift_pressed:
				stop_selected()
		KEY_SLASH:
			hud.toggle_help()
		KEY_TAB:
			hud.toggle_editor_panel(not editor.active)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			var slot: int = int(k.keycode) - int(KEY_1) + 1
			if k.shift_pressed or k.ctrl_pressed:
				group_slots[slot] = selection.duplicate()
				hud.notify("Group %d set" % slot)
			else:
				var arr: Array = group_slots.get(slot, [])
				var alive: Array = []
				for e in arr:
					if is_instance_valid(e):
						alive.append(e)
				set_selection(alive)

func _unhandled_input(event: InputEvent) -> void:
	if hud and hud.is_chat_open():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if hud and hud.is_mouse_over_ui() and mb.pressed:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if placement_id != "":
				_place_at(mouse_world_pos())
				return
			if target_power != "":
				_cast_power_here(mouse_world_pos())
				return
			if editor.active:
				editor.handle_click(mouse_world_pos())
				return
			dragging = true
			drag_start = mb.position
			drag_now = mb.position
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			if dragging:
				dragging = false
				drag_now = mb.position
				_finish_selection()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if placement_id != "":
				placement_id = ""
				hud.set_placement_hint("")
				return
			if target_power != "":
				target_power = ""
				hud.set_placement_hint("")
				return
			if editor.active:
				editor.remove_at(mouse_world_pos())
				return
			_right_click(mouse_world_pos())
	elif event is InputEventMouseMotion:
		if dragging:
			drag_now = (event as InputEventMouseMotion).position

func mouse_world_pos() -> Vector3:
	if camera == null:
		return Vector3.ZERO
	var mp := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	if absf(dir.y) < 0.001:
		return cam_target
	var t := -from.y / dir.y
	var p := from + dir * t
	return world.clamp_to_map(p)

func _enemy_unit_at(pos: Vector3) -> UnitEntity:
	var best: UnitEntity = null
	var best_d := 2.6
	for u in units:
		var ue := u as UnitEntity
		if ue == null or ue.is_dying:
			continue
		var d := ue.global_position.distance_to(pos)
		if d < best_d + float(ue.data.get("scale", 1.0)) * 0.8:
			best_d = d
			best = ue
	return best

func _building_at(pos: Vector3) -> BuildingEntity:
	var best: BuildingEntity = null
	var best_d := 6.0
	for b in buildings:
		var be := b as BuildingEntity
		if be == null or be.is_rubble:
			continue
		var d := be.global_position.distance_to(pos)
		if d < float(be.data.get("radius", 2.0)) + 1.2 and d < best_d:
			best_d = d
			best = be
	return best

func _resource_at(pos: Vector3) -> ResourceNode:
	var best: ResourceNode = null
	var best_d := 3.0
	for n in world.resource_nodes:
		var rn := n as ResourceNode
		if rn == null or rn.is_empty():
			continue
		var d := rn.global_position.distance_to(pos)
		if d < rn.radius + 1.0 and d < best_d:
			best_d = d
			best = rn
	return best

# --- Unit update ----------------------------------------------------------

func _update_unit(u: UnitEntity, delta: float) -> void:
	if u.is_dying:
		u.update_visual(delta)
		if u.death_timer > 1.8:
			_remove_unit(u)
		return
	if u.hp <= 0.0:
		_kill_unit(u, -1)
		return
	u.is_moving = false
	u.update_visual(delta)
	if u.attack_cd > 0.0:
		u.attack_cd -= delta
	if u.paused_for > 0.0:
		u.paused_for -= delta
		u.state = "idle"
		return
	match u.state:
		"gather":
			_update_gather(u, delta)
		"return":
			_update_return(u, delta)
		"build":
			_update_build(u, delta)
		"attack":
			_update_attack(u, delta)
		"convert":
			_update_convert(u, delta)
		"move", "patrol":
			if _step_unit(u, u.target_pos, delta, 0.7):
				if u.state == "patrol" and u.patrol.size() > 1:
					u.patrol.append(u.patrol.pop_front())
					u.target_pos = u.patrol[0]
				else:
					u.state = "idle"
		_:
			_update_idle(u, delta)

func _update_idle(u: UnitEntity, delta: float) -> void:
	if u.player < 0:
		return
	if u.attack_cd > 0.0:
		return
	var enemy := _nearest_enemy(u, 9.0)
	if enemy:
		u.state = "attack"
		u.target_unit = enemy
		u.attack_cd = 0.5

func _nearest_enemy(u: UnitEntity, radius: float) -> UnitEntity:
	var best: UnitEntity = null
	var best_d := radius
	for other in units:
		var oe := other as UnitEntity
		if oe == null or oe.is_dying or oe.player == u.player or oe.player < 0:
			continue
		if not is_visible(oe.global_position):
			continue
		var d := oe.global_position.distance_to(u.global_position)
		if d < best_d:
			best_d = d
			best = oe
	return best

func _update_gather(u: UnitEntity, delta: float) -> void:
	var node := u.target_node as ResourceNode
	if node == null or not is_instance_valid(node) or node.is_empty():
		_find_gather_target(u)
		return
	var stop_dist: float = node.radius + 1.2
	if u.carry_amount >= CARRY_CAP - 0.01:
		_deliver(u)
		return
	if _step_unit(u, node.global_position, delta, stop_dist):
		var rate := _gather_rate(u, node)
		var take: float = minf(rate * delta, node.amount)
		if take > 0.0:
			node.take(take)
			u.set_carry(node.res_kind(), u.carry_amount + take)
			stats["gathered"] = float(stats.get("gathered", 0.0)) + take
			if node.is_empty():
				world.remove_node(node)
				node.queue_free()
				u.target_node = null
				u.state = "idle"
				_find_gather_target(u)

func _gather_rate(u: UnitEntity, node: ResourceNode) -> float:
	var rate := 0.85
	if u.player >= 0 and u.player < players.size():
		var have: Array = players[u.player]["researched"]
		if node.res_kind() == "wood" and have.has("hand_axe"):
			rate *= 1.25
		if node.res_kind() == "wood" and have.has("bow_saw"):
			rate *= 1.5
		if node.res_kind() == "gold" and have.has("pick_axe"):
			rate *= 1.25
		if node.res_kind() == "food" and have.has("plow"):
			rate *= 1.3
		if node.res_kind() == "food" and have.has("husbandry"):
			rate *= 1.2
		if bool(players[u.player].get("frozen", false)):
			rate *= 0.5
	if bool(u.data.get("healer", false)):
		rate *= 0.7
	return rate * cheat_food_mult if node.res_kind() == "food" else rate

func _find_gather_target(u: UnitEntity) -> void:
	if u.player != 0 and u.player >= 0:
		var want := "wood"
		if bool(u.data.get("convertible", false)) and u.player > 0:
			want = ["wood", "food", "gold"][int(time / 30.0 + float(u.player)) % 3]
		var n := best_node_of_kind(want, u.global_position, u.player)
		if n:
			assign_gather(u, n)
			return
	u.state = "idle"

func _deliver(u: UnitEntity) -> void:
	var kind := u.carry_kind
	if kind == "":
		_find_gather_target(u)
		return
	var drop := _dropoff_for(u.player, kind, u.global_position)
	if drop == null:
		u.state = "idle"
		return
	u.home = u.target_node
	u.target_node = drop
	u.state = "return"

func _dropoff_for(p: int, kind: String, pos: Vector3) -> BuildingEntity:
	var best: BuildingEntity = null
	var best_d := 9999.0
	for b in buildings_of_player(p):
		if b.built_ratio < 0.999:
			continue
		var ok := false
		match kind:
			"wood":
				ok = b.building_id in ["town_center", "lumber_camp"]
			"gold":
				ok = b.building_id in ["town_center", "mining_camp"]
			"food":
				ok = b.building_id in ["town_center", "granary", "dock", "farm"]
			_:
				ok = b.building_id == "town_center"
		if not ok:
			continue
		var d := b.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = b
	return best

func _update_return(u: UnitEntity, delta: float) -> void:
	var b := u.target_node as BuildingEntity
	if b == null or not is_instance_valid(b) or b.is_rubble:
		_deliver(u)
		return
	if _step_unit(u, b.global_position, delta, float(b.data.get("radius", 2.0)) + 1.6):
		if u.carry_amount > 0.0:
			add_res(u.player, u.carry_kind, u.carry_amount)
			u.set_carry("", 0.0)
		var back := u.home as ResourceNode
		if back and is_instance_valid(back) and not back.is_empty():
			u.target_node = back
			u.state = "gather"
		else:
			u.home = null
			u.target_node = null
			u.state = "idle"
			_find_gather_target(u)

func _update_build(u: UnitEntity, delta: float) -> void:
	var b := u.target_node as BuildingEntity
	if b == null or not is_instance_valid(b) or b.is_rubble:
		u.state = "idle"
		u.target_node = null
		return
	var stop_dist: float = float(b.data.get("radius", 2.0)) + 1.6
	if _step_unit(u, b.global_position, delta, stop_dist):
		if b.built_ratio < 0.999:
			var add := 0.1 * cheat_build_mult * delta
			b.set_built_ratio(minf(1.0, b.built_ratio + add))
			b.hp = minf(b.max_hp, b.hp + b.max_hp * add)
			if b.built_ratio >= 0.999:
				notify_player("%s completed" % str(b.data.get("name", b.building_id)))
		elif b.hp < b.max_hp:
			b.hp = minf(b.max_hp, b.hp + b.max_hp * 0.06 * delta)
			b.set_hp_ratio(b.hp / maxf(b.max_hp, 1.0))
		else:
			u.state = "idle"
			u.target_node = null

func _update_attack(u: UnitEntity, delta: float) -> void:
	var target: Node3D = u.target_unit
	if target == null or not is_instance_valid(target):
		target = u.target_node
	if target == null or not is_instance_valid(target):
		u.state = "idle"
		u.target_unit = null
		u.target_node = null
		return
	var tu := target as UnitEntity
	var tb := target as BuildingEntity
	if tu and tu.is_dying:
		u.target_unit = null
		u.state = "idle"
		return
	if tb and tb.is_rubble:
		u.target_node = null
		u.state = "idle"
		return
	var reach := float(u.data.get("range", 1.4))
	var stop: float = reach * 0.8
	if tb:
		stop = float(tb.data.get("radius", 2.0)) + reach * 0.7
	if u.flying and tu:
		stop = reach * 0.8
	if _step_unit(u, target.global_position, delta, stop):
		if u.attack_cd <= 0.0:
			var atk := float(u.data.get("atk", 5.0))
			var rate := float(u.data.get("attack_rate", 1.2))
			u.attack_cd = 1.0 / maxf(rate, 0.2)
			u.play_attack()
			var cat := str(u.data.get("cat", ""))
			if reach > 2.5 and (cat in ["archer", "siege", "myth"] or reach >= 6.0):
				_fire_projectile(u, target, atk)
			else:
				apply_damage(target, atk, u.player, u)

func _fire_projectile(u: UnitEntity, target: Node3D, atk: float) -> void:
	var kind := "arrow"
	var cat := str(u.data.get("cat", ""))
	if cat == "siege":
		kind = "boulder"
	elif cat == "cavalry" or bool(u.data.get("scout", false)):
		kind = "javelin"
	var p := Projectile.new()
	add_child(p)
	p.setup(self, u, target, target.global_position, atk, kind, 30.0)
	p.global_position = u.global_position + Vector3(0, 1.6, 0)
	projectiles.append(p)

func apply_projectile_hit(proj: Projectile) -> void:
	if proj == null:
		return
	if projectiles.has(proj):
		projectiles.erase(proj)
	var target = proj.target
	if target != null and is_instance_valid(target):
		apply_damage(target, proj.damage, proj.shooter_player, proj.attacker)

func _update_convert(u: UnitEntity, delta: float) -> void:
	var target := u.target_unit as UnitEntity
	if target == null or not is_instance_valid(target) or target.player == u.player:
		u.state = "idle"
		u.target_unit = null
		return
	if _step_unit(u, target.global_position, delta, 4.0):
		u.work_timer += delta
		if u.work_timer >= 6.0 and bool(target.data.get("convertible", false)):
			u.work_timer = 0.0
			target.player = u.player
			target.accent = players[u.player]["color"] if u.player >= 0 and u.player < players.size() else Color.WHITE
			u.state = "idle"
			u.target_unit = null

func _step_unit(u: UnitEntity, dest: Vector3, delta: float, stop_dist: float) -> bool:
	var to := dest - u.global_position
	to.y = 0.0
	var dist := to.length()
	if dist <= stop_dist:
		return true
	var dir := to / maxf(dist, 0.001)
	var step := u.speed * cheat_speed_mult * delta
	var is_ship: bool = bool(u.data.get("ship", false))
	var next := u.global_position + dir * step
	next.y = u.global_position.y
	next = world.clamp_to_map(next)
	if is_ship:
		if not world.is_water(next):
			return false
	elif world.is_water(next):
		var alt := u.global_position + Vector3(dir.x, 0, 0) * step
		if world.is_water(alt):
			alt = u.global_position + Vector3(0, 0, dir.z) * step
		if world.is_water(alt):
			return false
		next = alt
	if _blocked_for(u, next):
		var alt2 := u.global_position + Vector3(dir.x, 0, 0) * step
		if not _blocked_for(u, alt2) and (is_ship == world.is_water(alt2)):
			next = alt2
		else:
			var alt3 := u.global_position + Vector3(0, 0, dir.z) * step
			if not _blocked_for(u, alt3) and (is_ship == world.is_water(alt3)):
				next = alt3
			else:
				return false
	u.global_position = next
	u.is_moving = true
	var yaw := atan2(dir.x, dir.z)
	u.rotation.y = lerp_angle(u.rotation.y, yaw, clampf(delta * 8.0, 0.0, 1.0))
	return false

func _blocked_for(u: UnitEntity, pos: Vector3) -> bool:
	for b in buildings:
		var be := b as BuildingEntity
		if be == null or be.is_rubble:
			continue
		var r := float(be.data.get("radius", 2.0)) * 1.05
		if be.global_position.distance_to(pos) < r:
			if u.state == "attack" and (u.target_node == be or u.target_unit == be):
				return false
			if u.state == "build" and u.target_node == be:
				return false
			if u.state == "return" and u.target_node == be:
				return false
			return true
	return false

# --- Combat ---------------------------------------------------------------

func apply_damage(target: Node, amount: float, attacker_player: int, attacker: Node = null) -> void:
	if target == null or not is_instance_valid(target):
		return
	var mult := 1.0
	var atk_cat := ""
	var a_myth := false
	var a_hero := false
	if attacker is UnitEntity:
		var au := attacker as UnitEntity
		atk_cat = str(au.data.get("cat", ""))
		a_myth = bool(au.data.get("myth", false))
		a_hero = bool(au.data.get("hero", false))
	if target is UnitEntity:
		var tu := target as UnitEntity
		if tu.is_dying:
			return
		if attacker_player >= 0 and tu.player == attacker_player:
			return
		var t_cat := str(tu.data.get("cat", ""))
		var t_myth := bool(tu.data.get("myth", false))
		var t_hero := bool(tu.data.get("hero", false))
		if a_hero and t_myth:
			mult = 3.0
		elif a_myth and t_hero:
			mult = 0.5
		elif atk_cat == "infantry" and t_cat == "cavalry":
			mult = 1.5
		elif atk_cat == "cavalry" and t_cat == "archer":
			mult = 1.5
		elif atk_cat == "archer" and t_cat == "infantry":
			mult = 1.5
		elif atk_cat == "siege":
			mult = 0.7
		elif atk_cat == "cavalry" and t_cat == "infantry":
			mult = 0.8
		mult *= _armor_mult(tu)
		var dmg := amount * mult
		tu.hp -= dmg
		tu.set_hp_ratio(tu.hp / maxf(tu.max_hp, 1.0))
		if attacker_player == 0 and tu.player != 0:
			stats["kills"] = int(stats.get("kills", 0)) + (1 if tu.hp <= 0.0 else 0)
		if tu.hp <= 0.0:
			_kill_unit(tu, attacker_player)
	elif target is BuildingEntity:
		var tb := target as BuildingEntity
		if tb.is_rubble or (attacker_player >= 0 and tb.player == attacker_player):
			return
		if atk_cat == "siege":
			mult = 3.0
		elif a_myth:
			mult = 1.4
		elif a_hero:
			mult = 1.6
		else:
			mult = 0.55
		tb.hp -= amount * mult
		tb.set_hp_ratio(tb.hp / maxf(tb.max_hp, 1.0))
		if tb.hp <= 0.0:
			_destroy_building(tb, attacker_player)

func _armor_mult(u: UnitEntity) -> float:
	if u.player < 0 or u.player >= players.size():
		return 1.0
	var have: Array = players[u.player]["researched"]
	var m := 1.0
	if have.has("iron_mail"):
		m *= 0.75
	elif have.has("bronze_armor"):
		m *= 0.85
	if float(u.data.get("armor_buff", 0.0)) > 0.0:
		m *= 0.8
	return m

func _kill_unit(u: UnitEntity, killer_player: int) -> void:
	if u.is_dying:
		return
	u.start_death()
	u.state = "dead"
	u.target_unit = null
	u.target_node = null
	if u.player >= 0 and u.player < players.size():
		if str(players[u.player]["civ"]) == "norse" and killer_player >= 0 and killer_player < players.size():
			add_res(u.player, "favor", 1.2)
	if killer_player == 0 and u.player != 0:
		stats["kills"] = int(stats.get("kills", 0)) + 1
	elif u.player == 0:
		stats["losses"] = int(stats.get("losses", 0)) + 1

func _remove_unit(u: UnitEntity) -> void:
	if units.has(u):
		units.erase(u)
	if selection.has(u):
		selection.erase(u)
	if is_instance_valid(u):
		u.queue_free()

func _destroy_building(b: BuildingEntity, killer_player: int) -> void:
	if b.is_rubble:
		return
	b.hp = 0.0
	b.set_rubble()
	b.queue.clear()
	if killer_player == 0 and b.player != 0:
		stats["kills"] = int(stats.get("kills", 0)) + 2
	elif b.player == 0:
		stats["losses"] = int(stats.get("losses", 0)) + 2
	notify_player("%s destroyed" % str(b.data.get("name", b.building_id)))

func _update_building(b: BuildingEntity, delta: float) -> void:
	if b.is_rubble:
		return
	b.set_hp_ratio(b.hp / maxf(b.max_hp, 1.0))
	if b.built_ratio < 0.999:
		return
	if not b.queue.is_empty():
		var item: Dictionary = b.queue[0]
		b.queue_progress += delta
		if b.queue_progress >= float(item.get("time", 10.0)):
			b.queue_progress = 0.0
			b.queue.pop_front()
			if str(item.get("type", "")) == "unit":
				var uid := str(item.get("id", ""))
				var r := float(b.data.get("radius", 2.0)) + 2.0
				var spot := b.global_position + Vector3(cos(randf() * TAU) * r, 0, sin(randf() * TAU) * r)
				spawn_unit(b.player, uid, spot)
				stats["trained"] = int(stats.get("trained", 0)) + 1
			else:
				research_tech_for(b.player, str(item.get("id", "")))
	if b.building_id == "market":
		b.market_trade_timer += delta
		if b.market_trade_timer >= 1.0:
			b.market_trade_timer = 0.0
			add_res(b.player, "gold", 0.5)

# --- Placement ------------------------------------------------------------

func begin_placement(id: String) -> void:
	var table := GameData.buildings()
	if not table.has(id):
		return
	var d: Dictionary = table[id]
	if not can_afford(0, d.get("cost", {})):
		notify_player("Not enough resources")
		return
	placement_id = id
	if hud:
		hud.set_placement_hint("Place %s — left click to build, right click to cancel" % str(d.get("name", id)))

func _place_at(pos: Vector3) -> void:
	var id := placement_id
	placement_id = ""
	if hud:
		hud.set_placement_hint("")
	if id == "":
		return
	place_building(0, id, pos, false)

func place_building(p: int, id: String, pos: Vector3, instant: bool = false) -> BuildingEntity:
	var table := GameData.buildings()
	if not table.has(id):
		return null
	var d: Dictionary = table[id]
	var cost: Dictionary = d.get("cost", {})
	if not instant:
		if not can_afford(p, cost):
			return null
		if _overlaps(pos, float(d.get("radius", 2.0))):
			notify_player("Cannot build there")
			return null
		if world.is_water(pos):
			notify_player("Cannot build on water")
			return null
		pay(p, cost)
	var b := spawn_building(p, id, pos, 1.0 if instant else 0.0)
	if b == null:
		return null
	if not instant:
		b.set_built_ratio(0.04)
		b.hp = maxf(b.max_hp * 0.06, 1.0)
		b.set_hp_ratio(b.hp / maxf(b.max_hp, 1.0))
	if not instant:
		# Send the closest idle villager to work on it
		var best: UnitEntity = null
		var best_d := 40.0
		for u in units_of_player(p):
			if not bool(u.data.get("villager", false)):
				continue
			var dd := u.global_position.distance_to(pos)
			if dd < best_d:
				best_d = dd
				best = u
		if best:
			best.state = "build"
			best.target_node = b
			best.target_unit = null
	return b

func _overlaps(pos: Vector3, radius: float) -> bool:
	for b in buildings:
		var be := b as BuildingEntity
		if be == null or be.is_rubble:
			continue
		if be.global_position.distance_to(pos) < radius + float(be.data.get("radius", 2.0)) * 0.85:
			return true
	for n in world.resource_nodes:
		var rn := n as ResourceNode
		if rn == null or rn.is_empty():
			continue
		if rn.global_position.distance_to(pos) < radius + rn.radius * 0.8:
			return true
	return false

func ai_build_spot(p: int) -> Vector3:
	var base := Vector3.ZERO
	var tcs := buildings_of(p, "town_center")
	if tcs.size() > 0:
		base = tcs[0].global_position
	elif p >= 0:
		base = Vector3.ZERO
	for i in range(30):
		var a := randf() * TAU
		var d := 8.0 + randf() * 14.0
		var pos := base + Vector3(cos(a) * d, 0, sin(a) * d)
		if world.is_water(pos):
			continue
		if _overlaps(pos, 2.4):
			continue
		return pos
	return base + Vector3(6.0, 0, 6.0)

func best_node_of_kind(kind: String, pos: Vector3, p: int) -> ResourceNode:
	var best: ResourceNode = null
	var best_d := 9999.0
	for n in world.resource_nodes:
		var rn := n as ResourceNode
		if rn == null or rn.is_empty():
			continue
		if rn.res_kind() != kind:
			continue
		if world.is_water(rn.global_position):
			continue
		var d := rn.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = rn
	return best

func nearest_enemy_position(p: int, from: Vector3) -> Vector3:
	var best := from + Vector3(20, 0, 0)
	var best_d := 99999.0
	for b in buildings:
		var be := b as BuildingEntity
		if be == null or be.is_rubble or be.player == p or be.player < 0:
			continue
		var d := be.global_position.distance_to(from)
		if d < best_d:
			best_d = d
			best = be.global_position
	return best

func order_group_attack(arr: Array, pos: Vector3) -> void:
	for e in arr:
		var u := e as UnitEntity
		if u == null:
			continue
		u.state = "move"
		u.target_pos = pos
		u.target_unit = null
		u.target_node = null

# --- Fog of war -----------------------------------------------------------

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / FOG_CELL)), int(floor(p.z / FOG_CELL)))

func _update_fog() -> void:
	fog_visible.clear()
	for b in buildings_of_player(0):
		if b.is_rubble:
			continue
		var center := b.global_position
		var radius := 18.0
		if b.building_id == "town_center":
			radius = 22.0
		elif b.building_id in ["tower", "lighthouse", "mirror_tower", "fortress"]:
			radius = 24.0
		_reveal_circle(center, radius)
	for u in units_of_player(0):
		_reveal_circle(u.global_position, 12.0)
	if cheat_reveal:
		for x in range(-45, 46):
			for z in range(-45, 46):
				fog_explored[Vector2i(x, z)] = true
	if hud:
		hud.update_fog_overlay()
	_entity_visibility()

func _reveal_circle(center: Vector3, radius: float) -> void:
	var cells := int(radius / FOG_CELL) + 1
	var c := _cell(center)
	for dx in range(-cells, cells + 1):
		for dz in range(-cells, cells + 1):
			var cell := Vector2i(c.x + dx, c.y + dz)
			var wp := Vector3(float(cell.x) * FOG_CELL, 0, float(cell.y) * FOG_CELL)
			if wp.distance_to(center) <= radius:
				fog_explored[cell] = true
				fog_visible[cell] = true

func is_explored(pos: Vector3) -> bool:
	if cheat_reveal:
		return true
	return fog_explored.has(_cell(pos))

func is_visible(pos: Vector3) -> bool:
	if cheat_reveal:
		return true
	return fog_visible.has(_cell(pos))

func _entity_visibility() -> void:
	for u in units:
		var ue := u as UnitEntity
		if ue == null:
			continue
		if ue.player == 0:
			ue.visible = true
		else:
			ue.visible = is_visible(ue.global_position)
	for b in buildings:
		var be := b as BuildingEntity
		if be == null:
			continue
		if be.player == 0 or be.player < 0:
			be.visible = true
		else:
			be.visible = is_explored(be.global_position)

func minimap_jump(world_pos: Vector2) -> void:
	cam_target = Vector3(world_pos.x, 0, world_pos.y)

func minimap_flare(world_pos: Vector3) -> void:
	flares.append({"pos": world_pos, "t": 4.0})

# --- Victory, campaign, score ---------------------------------------------

func _player_alive(p: int) -> bool:
	if p < 0 or p >= players.size():
		return false
	if bool(players[p].get("resign", false)):
		return false
	return not buildings_of_player(p).is_empty() or not units_of_player(p).is_empty()

func _check_victory() -> void:
	if match_over or mode == "editor":
		return
	if hud and hud.is_cinematic_playing():
		return
	var enemies_alive := false
	for p in range(1, players.size()):
		if _player_alive(p):
			enemies_alive = true
	if mode == "campaign":
		var won := false
		match mission_win:
			"survive":
				won = mission_time >= float(CampaignData.mission(campaign_name, campaign_index).get("time", 300.0))
			"reach":
				var heroes: Array = []
				for u in units_of_player(0):
					if bool(u.data.get("hero", false)):
						heroes.append(u)
				for u in units_of_player(0):
					if u.global_position.distance_to(mission_target) < 12.0:
						won = true
						break
				if heroes.is_empty() and mission_win == "reach":
					pass
			_:
				won = not enemies_alive
		if won:
			_end_match(true)
		elif not _player_alive(0):
			_end_match(false)
		return
	if not _player_alive(0):
		_end_match(false)
	elif not enemies_alive:
		_end_match(true)

func _end_match(won: bool) -> void:
	if match_over:
		return
	match_over = true
	for u in selected_units():
		u.set_selected(false, true)
	selection.clear()
	if hud:
		hud.banner("Victory" if won else "Defeat", 3.0)
		hud.show_postgame(postgame_data(won))
	if won and mode == "campaign":
		SaveSystem.autosave_campaign(self, campaign_name, campaign_index)

func postgame_data(won: bool) -> Dictionary:
	return {
		"won": won,
		"time": time,
		"kills": int(stats.get("kills", 0)),
		"losses": int(stats.get("losses", 0)),
		"built": int(stats.get("built", 0)),
		"trained": int(stats.get("trained", 0)),
		"gathered": float(stats.get("gathered", 0.0)),
		"score": score_data(),
		"campaign": campaign_name,
		"mission": campaign_index,
	}

func score_data() -> Array:
	var out: Array = []
	for p in range(players.size()):
		var score := 0
		score += units_of_player(p).size() * 30
		score += buildings_of_player(p).size() * 50
		score += int(float(players[p]["res"].get("food", 0.0)) / 10.0)
		score += int(float(players[p]["res"].get("wood", 0.0)) / 10.0)
		score += int(float(players[p]["res"].get("gold", 0.0)) / 10.0)
		if p == 0:
			score += int(stats.get("kills", 0)) * 40
		out.append({
			"name": str(players[p]["name"]),
			"score": score,
			"pop": "%d/%d" % [pop_used(p), pop_cap(p)],
			"age": str(GameData.ages()[age_of(p)]["name"]),
			"alive": _player_alive(p),
			"team": int(players[p]["team"]),
		})
	return out

func improvements_data() -> Array:
	var out: Array = []
	var have: Array = players[0]["researched"] if players.size() > 0 else []
	for t in GameData.techs():
		var td: Dictionary = t
		if have.has(str(td.get("id", ""))):
			out.append("%s — researched" % str(td.get("name", "")))
		else:
			out.append("%s — %s" % [str(td.get("name", "")), str(td.get("desc", ""))])
	return out

func civ_chart_data() -> Array:
	var out: Array = []
	if players.is_empty():
		return out
	var civ := str(players[0]["civ"])
	var info: Dictionary = GameData.civs()[civ]
	out.append("Culture: %s" % str(info.get("name", civ)))
	out.append("Favor: %s" % str(info.get("favor", "")))
	out.append("Major god: %s" % str(players[0]["major"]))
	var minor: Array = players[0]["minor"]
	if minor.is_empty():
		out.append("Minor gods: none yet")
	else:
		out.append("Minor gods: %s" % ", ".join(minor))
	var unit_names: Array = []
	for k in GameData.units().keys():
		var d: Dictionary = GameData.units()[k]
		if str(d.get("civ", "")) == civ:
			unit_names.append(str(d.get("name", k)))
	out.append("Unique units: %s" % ", ".join(unit_names))
	return out

# --- Chat and cheats ------------------------------------------------------

func submit_chat(text: String) -> void:
	var t := text.strip_edges()
	if t == "":
		return
	var upper := t.to_upper()
	var cheats: Dictionary = GameData.cheats()
	if cheats.has(upper):
		_apply_cheat(str(cheats[upper]))
		return
	# Simple commands in the chat line
	var parts := t.split(" ", false)
	if parts.size() >= 2:
		var cmd := str(parts[0]).to_lower()
		match cmd:
			"flare":
				minimap_flare(cam_target)
				notify_player("Map flared")
				return
			"tribute":
				if parts.size() >= 4:
					tribute(0, int(parts[1]), str(parts[2]).to_lower(), float(parts[3]))
				return
			"power":
				use_power(str(parts[1]))
				return
	notify_player("Unknown command or cheat")

func _apply_cheat(id: String) -> void:
	match id:
		"gold1000":
			add_res(0, "gold", 1000.0)
		"food1000":
			add_res(0, "food", 1000.0)
		"wood1000":
			add_res(0, "wood", 1000.0)
		"favor_full":
			add_res(0, "favor", 500.0)
		"reveal":
			cheat_reveal = true
			_reveal_all(0)
		"hide_map":
			cheat_reveal = false
			fog_explored.clear()
			_update_fog()
		"night":
			var env := WorldEnvironment.new()
			var e := Environment.new()
			e.background_mode = Environment.BG_COLOR
			e.background_color = Color(0.05, 0.07, 0.15)
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.3, 0.35, 0.5)
			e.ambient_light_energy = 0.5
			env.environment = e
			add_child(env)
		"red_water":
			water_edge_x = water_edge_x
			for c in world.get_children():
				if c.name == "Water":
					var mi := c as MeshInstance3D
					if mi:
						var m := mi.material_override as StandardMaterial3D
						if m:
							m.albedo_color = Color(0.55, 0.1, 0.1, 0.9)
							m.emission = Color(0.4, 0.05, 0.05)
		"animals_minimap":
			pass
		"next_scenario":
			if mode == "campaign":
				next_mission()
			else:
				notify_player("Not in a campaign")
		"win":
			_end_match(true)
		"reuse_power":
			free_powers = true
			notify_player("God powers are now reusable")
		"wrath", "power_meteor":
			_cast_power("meteor", mouse_world_pos(), 0)
		"pandora":
			add_res(0, "gold", 1000.0)
			add_res(0, "food", 1000.0)
			add_res(0, "wood", 1000.0)
			add_res(0, "favor", 200.0)
		"power_walking_woods":
			_cast_power("walking_woods", mouse_world_pos(), 0)
		"goats":
			for i in range(4):
				spawn_unit(-1, "ulmfsark", mouse_world_pos() + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))
		"campaign_heroes":
			for uid in ["hero_greek", "hersir", "pharaoh", "oracle"]:
				spawn_unit(0, uid, cam_target + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)))
		"laser_bear":
			spawn_unit(0, "nemean_lion", cam_target + Vector3(4, 0, 4))
			notify_player("Laser bear deployed")
		"forkboy":
			spawn_unit(0, "hoplite", cam_target + Vector3(-4, 0, 4))
		"hippo":
			spawn_unit(0, "war_elephant", cam_target + Vector3(0, 0, 6))
		"monkeys":
			for i in range(6):
				spawn_unit(-1, "slinger", cam_target + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)))
		"slow_units":
			cheat_speed_mult = 0.5
			notify_player("Units slowed")
		"fast_game":
			game_speed = 2.0
			notify_player("Game speed doubled")
		"fast_build":
			cheat_build_mult = 6.0
			notify_player("Building is fast")
		"ai_handicap":
			cheat_ai_handicap = 0.5
			for p in range(1, players.size()):
				players[p]["res"] = {"food": 50.0, "wood": 50.0, "gold": 20.0, "favor": 0.0}
			notify_player("AI handicapped")
		"more_food":
			cheat_food_mult = 2.0
			notify_player("Gathering food is doubled")
		_:
			notify_player("Cheat has no effect here")

func notify_player(text: String) -> void:
	if hud:
		hud.notify(text)

func tribute(from: int, to: int, kind: String, amount: float) -> void:
	if from < 0 or from >= players.size() or to < 0 or to >= players.size() or from == to:
		return
	if not can_afford(from, {kind: amount}):
		notify_player("Not enough to tribute")
		return
	add_res(from, kind, -amount)
	add_res(to, kind, amount)
	notify_player("%s sent %d %s to %s" % [str(players[from]["name"]), int(amount), kind, str(players[to]["name"])])

# --- Menu actions ---------------------------------------------------------

func toggle_pause() -> void:
	paused = not paused
	if hud:
		hud.set_paused(paused)

func set_speed(s: float) -> void:
	game_speed = clampf(s, 0.25, 4.0)

func restart_match() -> void:
	if mode == "campaign" and campaign_name != "":
		start_mission(campaign_name, campaign_index)
	else:
		start_skirmish(settings)

func resign() -> void:
	_end_match(false)

func next_mission() -> void:
	if mode != "campaign":
		return
	var next := campaign_index + 1
	if next >= CampaignData.mission_count(campaign_name):
		var nxt_campaign := CampaignData.next_campaign(campaign_name)
		if nxt_campaign == "":
			if hud:
				hud.banner("Campaign complete", 5.0)
			return
		start_mission(nxt_campaign, 0)
		return
	start_mission(campaign_name, next)

func save_slot(slot: String) -> void:
	if SaveSystem.save_match(self, slot):
		notify_player("Saved to %s" % slot)
	else:
		notify_player("Could not save")

func load_slot(slot: String) -> void:
	if SaveSystem.load_match(self, slot):
		notify_player("Loaded %s" % slot)
	else:
		notify_player("No save in %s" % slot)

func save_list() -> Array:
	return SaveSystem.list_saves()

# --- Editor helpers -------------------------------------------------------

func toggle_editor() -> void:
	editor.toggle(not editor.active)

func on_editor_toggled(on: bool) -> void:
	if hud:
		hud.set_editor_mode(on)
	if on:
		paused = true
		match_over = false
		notify_player("Editor: choose a brush and click the map")
	else:
		paused = false

func editor_add_resource(kind: String, pos: Vector3) -> void:
	world.add_resource_node(kind, pos)

func editor_remove_at(pos: Vector3) -> void:
	var u := _enemy_unit_at(pos)
	if u:
		_remove_unit(u)
		return
	var b := _building_at(pos)
	if b:
		buildings.erase(b)
		b.queue_free()
		return
	var n := _resource_at(pos)
	if n:
		world.remove_node(n)
		n.queue_free()

func editor_to_dict() -> Dictionary:
	var bl: Array = []
	for b in buildings:
		bl.append({"id": b.building_id, "player": b.player, "pos": [b.global_position.x, b.global_position.z], "built": b.built_ratio, "hp": b.hp})
	var ul: Array = []
	for u in units:
		ul.append({"id": str(u.data.get("id", "")), "player": u.player, "pos": [u.global_position.x, u.global_position.z], "hp": u.hp})
	var nl: Array = []
	for n in world.resource_nodes:
		var rn := n as ResourceNode
		if rn:
			nl.append({"kind": rn.kind, "pos": [rn.global_position.x, rn.global_position.z], "amount": rn.amount})
	return {"buildings": bl, "units": ul, "nodes": nl, "map": str(settings.get("map", "Arabia"))}

func editor_load_dict(d: Dictionary) -> void:
	_reset_state()
	mode = "editor"
	world.clear_all()
	world.generate(int(settings.get("seed", 1)), str(d.get("map", "Arabia")), [])
	water_edge_x = world.water_edge_x
	_create_players(2, ["greek", "egyptian"], ["Zeus", "Ra"], [0, 1])
	for e in d.get("nodes", []):
		var nd: Dictionary = e
		var pos: Array = nd.get("pos", [0, 0])
		world.add_resource_node(str(nd.get("kind", "tree")), Vector3(float(pos[0]), 0, float(pos[1])))
	for e in d.get("buildings", []):
		var bd: Dictionary = e
		var pos2: Array = bd.get("pos", [0, 0])
		var b := spawn_building(int(bd.get("player", 0)), str(bd.get("id", "house")), Vector3(float(pos2[0]), 0, float(pos2[1])), float(bd.get("built", 1.0)))
		if b:
			b.hp = float(bd.get("hp", b.max_hp))
	for e in d.get("units", []):
		var ud: Dictionary = e
		var pos3: Array = ud.get("pos", [0, 0])
		var u := spawn_unit(int(ud.get("player", 0)), str(ud.get("id", "hoplite")), Vector3(float(pos3[0]), 0, float(pos3[1])))
		if u:
			u.hp = float(ud.get("hp", u.max_hp))
	_update_fog()

# --- Save / load ----------------------------------------------------------

func to_dict() -> Dictionary:
	var bl: Array = []
	for b in buildings:
		var be := b as BuildingEntity
		if be == null:
			continue
		bl.append({
			"id": be.building_id, "player": be.player,
			"pos": [be.global_position.x, be.global_position.z],
			"hp": be.hp, "built": be.built_ratio,
		})
	var ul: Array = []
	for u in units:
		var ue := u as UnitEntity
		if ue == null or ue.is_dying:
			continue
		ul.append({
			"id": str(ue.data.get("id", "")), "player": ue.player,
			"pos": [ue.global_position.x, ue.global_position.z],
			"hp": ue.hp, "state": ue.state,
		})
	var nl: Array = []
	for n in world.resource_nodes:
		var rn := n as ResourceNode
		if rn == null:
			continue
		nl.append({"kind": rn.kind, "pos": [rn.global_position.x, rn.global_position.z], "amount": rn.amount})
	var pl: Array = []
	for p in players:
		pl.append({
			"name": p["name"], "civ": p["civ"], "team": p["team"],
			"age": p["age"], "major": p["major"], "minor": p["minor"],
			"myth_units": p["myth_units"], "god_techs": p["god_techs"],
			"powers": p["powers"], "researched": p["researched"],
			"res": p["res"], "alive": p["alive"],
		})
	return {
		"version": 1, "seed": world.seed_value, "map": world.map_name,
		"mode": mode, "campaign": campaign_name, "mission": campaign_index,
		"mission_win": mission_win, "mission_time": mission_time,
		"time": time, "settings": settings, "objectives": objectives,
		"players": pl, "buildings": bl, "units": ul, "nodes": nl,
		"camera": [cam_target.x, cam_target.z, cam_yaw, cam_distance],
		"stats": stats,
	}

func load_from_dict(d: Dictionary) -> void:
	_reset_state()
	world.clear_all()
	mode = str(d.get("mode", "skirmish"))
	campaign_name = str(d.get("campaign", ""))
	campaign_index = int(d.get("mission", 0))
	mission_win = str(d.get("mission_win", "destroy"))
	mission_time = float(d.get("mission_time", 0.0))
	settings = (d.get("settings", {}) as Dictionary).duplicate(true)
	objectives = (d.get("objectives", []) as Array).duplicate()
	if not settings.has("seed"):
		settings["seed"] = int(d.get("seed", 1))
	world.generate(int(d.get("seed", 1)), str(d.get("map", "Arabia")), [])
	water_edge_x = world.water_edge_x
	_create_players((d.get("players", []) as Array).size(), [], [], [])
	var pl: Array = d.get("players", [])
	for i in range(mini(pl.size(), players.size())):
		var pd: Dictionary = pl[i]
		players[i]["name"] = str(pd.get("name", players[i]["name"]))
		players[i]["civ"] = str(pd.get("civ", players[i]["civ"]))
		players[i]["team"] = int(pd.get("team", players[i]["team"]))
		players[i]["age"] = int(pd.get("age", 0))
		players[i]["major"] = str(pd.get("major", players[i]["major"]))
		players[i]["minor"] = (pd.get("minor", []) as Array).duplicate()
		players[i]["myth_units"] = (pd.get("myth_units", []) as Array).duplicate()
		players[i]["god_techs"] = (pd.get("god_techs", []) as Array).duplicate()
		players[i]["powers"] = (pd.get("powers", []) as Array).duplicate()
		players[i]["researched"] = (pd.get("researched", []) as Array).duplicate()
		players[i]["res"] = (pd.get("res", players[i]["res"]) as Dictionary).duplicate()
	# Resource nodes from the save
	for n in world.resource_nodes:
		if is_instance_valid(n):
			n.queue_free()
	world.resource_nodes.clear()
	for e in d.get("nodes", []):
		var nd: Dictionary = e
		var pos: Array = nd.get("pos", [0, 0])
		var rn := world.add_resource_node(str(nd.get("kind", "tree")), Vector3(float(pos[0]), 0, float(pos[1])))
		if rn:
			rn.amount = float(nd.get("amount", rn.amount))
	for e in d.get("buildings", []):
		var bd: Dictionary = e
		var pos2: Array = bd.get("pos", [0, 0])
		var b := spawn_building(int(bd.get("player", 0)), str(bd.get("id", "house")), Vector3(float(pos2[0]), 0, float(pos2[1])), float(bd.get("built", 1.0)))
		if b:
			b.hp = float(bd.get("hp", b.max_hp))
			b.set_hp_ratio(b.hp / maxf(b.max_hp, 1.0))
	for e in d.get("units", []):
		var ud: Dictionary = e
		var pos3: Array = ud.get("pos", [0, 0])
		var u := spawn_unit(int(ud.get("player", 0)), str(ud.get("id", "hoplite")), Vector3(float(pos3[0]), 0, float(pos3[1])))
		if u:
			u.hp = float(ud.get("hp", u.max_hp))
			u.set_hp_ratio(u.hp / maxf(u.max_hp, 1.0))
	for i in range(1, players.size()):
		var ai := AIController.new()
		ai.setup(self, i, str(settings.get("difficulty", "Balanced")), Vector3.ZERO)
		ais.append(ai)
	time = float(d.get("time", 0.0))
	stats = (d.get("stats", stats) as Dictionary).duplicate()
	var c: Array = d.get("camera", [0, 0, 0, 34])
	cam_target = Vector3(float(c[0]), 0, float(c[1]))
	cam_yaw = float(c[2])
	cam_distance = float(c[3])
	match_over = false
	_update_fog()
	if hud:
		hud.set_objectives(objectives)
		hud.banner("Loaded: %s" % str(world.map_name), 2.5)
