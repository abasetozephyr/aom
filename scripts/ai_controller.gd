class_name AIController
extends RefCounted

# A compact but real opponent: builds houses, trains villagers and an army,
# assigns idle villagers, defends, and attacks in waves. Personality tunes the
# numbers (see GameData.ai_personalities()).

var main_ref: Node = null
var player: int = 1
var personality: String = "Balanced"
var base_pos: Vector3 = Vector3.ZERO
var think_timer: float = 0.0
var attack_timer: float = 25.0
var scout_timer: float = 0.0

const PERSONALITY := {
	"Balanced": {"villagers": 16, "army": 10, "attack_every": 70.0, "house_buffer": 4},
	"Aggressive": {"villagers": 14, "army": 8, "attack_every": 50.0, "house_buffer": 3},
	"Defensive": {"villagers": 18, "army": 14, "attack_every": 95.0, "house_buffer": 5},
	"Turtle": {"villagers": 18, "army": 18, "attack_every": 130.0, "house_buffer": 6},
	"Rusher": {"villagers": 12, "army": 6, "attack_every": 38.0, "house_buffer": 2},
	"Hunter": {"villagers": 15, "army": 9, "attack_every": 65.0, "house_buffer": 3},
	"Coward": {"villagers": 20, "army": 20, "attack_every": 200.0, "house_buffer": 6},
	"Psychopath": {"villagers": 13, "army": 7, "attack_every": 45.0, "house_buffer": 2},
	"Harvester": {"villagers": 22, "army": 16, "attack_every": 110.0, "house_buffer": 6},
	"Deathmatch": {"villagers": 10, "army": 24, "attack_every": 55.0, "house_buffer": 2},
}

func setup(p_main: Node, p_player: int, p_personality: String, p_base: Vector3) -> void:
	main_ref = p_main
	player = p_player
	personality = p_personality
	base_pos = p_base
	attack_timer = 45.0

func _cfg() -> Dictionary:
	var c: Dictionary = PERSONALITY.get(personality, PERSONALITY["Balanced"])
	return c

func update(delta: float) -> void:
	if main_ref == null:
		return
	if bool(main_ref.get("match_over")):
		return
	think_timer -= delta
	scout_timer -= delta
	attack_timer -= delta
	if think_timer > 0.0:
		return
	think_timer = 1.6
	var cfg := _cfg()
	var m := main_ref
	var tcs: Array = m.call("buildings_of", player, "town_center")
	if tcs.is_empty():
		var any_b: Array = m.call("buildings_of_player", player)
		if any_b.is_empty():
			return
	# Population
	var pop_used: int = int(m.call("pop_used", player))
	var pop_cap: int = int(m.call("pop_cap", player))
	if pop_cap - pop_used <= int(cfg["house_buffer"]):
		if int(m.call("count_buildings", player, "house")) < 25:
			var spot: Vector3 = m.call("ai_build_spot", player)
			m.call("place_building", player, "house", spot, false)
	# Economy buildings
	if int(m.call("count_buildings", player, "granary")) == 0 and tcs.size() > 0:
		m.call("place_building", player, "granary", m.call("ai_build_spot", player), false)
	if int(m.call("count_buildings", player, "lumber_camp")) == 0:
		m.call("place_building", player, "lumber_camp", m.call("ai_build_spot", player), false)
	if int(m.call("count_buildings", player, "mining_camp")) == 0:
		m.call("place_building", player, "mining_camp", m.call("ai_build_spot", player), false)
	if int(m.call("count_buildings", player, "temple")) == 0:
		m.call("place_building", player, "temple", m.call("ai_build_spot", player), false)
	if int(m.call("count_buildings", player, "market")) == 0 and int(m.call("age_of", player)) >= 1:
		m.call("place_building", player, "market", m.call("ai_build_spot", player), false)
	# Military buildings
	var mil: int = int(m.call("count_buildings", player, "barracks")) + int(m.call("count_buildings", player, "archery")) + int(m.call("count_buildings", player, "stable"))
	if mil < 2 and int(m.call("age_of", player)) >= 1:
		m.call("place_building", player, m.call("military_building_id", player), m.call("ai_build_spot", player), false)
	if int(m.call("age_of", player)) >= 1 and int(m.call("count_buildings", player, "armory")) == 0:
		m.call("place_building", player, "armory", m.call("ai_build_spot", player), false)
	# Villagers
	var villagers: int = int(m.call("count_units", player, "civilian"))
	if villagers < int(cfg["villagers"]) and tcs.size() > 0:
		m.call("queue_train", tcs[0], m.call("villager_id", player))
	# Assign idle villagers to the best node
	var idle: Array = m.call("idle_villagers", player)
	for u in idle:
		var kind := "wood"
		if villagers > 6:
			var roll: int = (player + int(Time.get_ticks_msec() / 1000)) % 3
			if roll == 0:
				kind = "food"
			elif roll == 1:
				kind = "gold"
		var node: ResourceNode = m.call("best_node_of_kind", kind, u.global_position, player)
		if node:
			m.call("assign_gather", u, node)
	# Army
	var army: Array = m.call("army_of", player)
	if army.size() < int(cfg["army"]):
		for b in m.call("buildings_of_player", player):
			var be := b as BuildingEntity
			if be == null or be.is_rubble:
				continue
			if be.building_id in ["barracks", "archery", "stable", "siege_workshop", "temple", "fortress"]:
				var opts: Array = m.call("units_for_building", be, player)
				if opts.size() > 0:
					var pick: Dictionary = opts[int(Time.get_ticks_msec() / 3000) % opts.size()]
					m.call("queue_train", be, str(pick.get("id", "")))
	# Attack wave
	if attack_timer <= 0.0:
		attack_timer = float(cfg["attack_every"])
		var force: Array = m.call("army_of", player)
		if force.size() >= int(cfg["army"]) * 0.75:
			var target_pos: Vector3 = m.call("nearest_enemy_position", player, base_pos)
			m.call("order_group_attack", force, target_pos)
	# Age up
	if int(m.call("age_of", player)) < 3:
		m.call("advance_age_for_ai", player)
