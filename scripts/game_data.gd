class_name GameData
extends RefCounted

# Central data tables. Names match the original games. Effects are implemented in main.gd.
# Cost dictionaries use keys: food, wood, gold, favor.

static func civs() -> Dictionary:
	return {
		"greek": {
			"name": "Greeks", "favor": "Temple prayer",
			"major_gods": ["Zeus", "Hades", "Poseidon"],
			"villager": "Villager",
			"barracks": "Barracks", "range": "Archery Range", "stable": "Stable",
			"siege": "Siege Workshop", "support": "Armory",
			"accent": Color(0.35, 0.55, 0.95),
		},
		"egyptian": {
			"name": "Egyptians", "favor": "Monuments",
			"major_gods": ["Ra", "Isis", "Set"],
			"villager": "Laborer",
			"barracks": "Barracks", "range": "Archery Range", "stable": "Stable",
			"siege": "Siege Workshop", "support": "Lighthouse",
			"accent": Color(0.95, 0.75, 0.25),
		},
		"norse": {
			"name": "Norse", "favor": "Combat and heroes",
			"major_gods": ["Odin", "Thor", "Loki"],
			"villager": "Gatherer",
			"barracks": "Longhouse", "range": "Longhouse", "stable": "Stable",
			"siege": "Siege Workshop", "support": "Fortress",
			"accent": Color(0.55, 0.75, 0.95),
		},
		"atlantean": {
			"name": "Atlanteans", "favor": "Town Centers controlled",
			"major_gods": ["Kronos", "Oranos", "Gaia"],
			"villager": "Citizen",
			"barracks": "Counter Barracks", "range": "Counter Barracks", "stable": "Stable",
			"siege": "Siege Workshop", "support": "Mirror Tower",
			"accent": Color(0.45, 0.9, 0.75),
		},
	}

static func minor_gods(major: String) -> Dictionary:
	# age -> [god name, god power id, myth unit id, technology name]
	var table := {
		"Zeus": ["Athena", "bolt", "minotaur", "Iron Mail"],
		"Hades": ["Aphrodite", "gates", "hydra", "Vaults"],
		"Poseidon": ["Hippolyta", "implosion", "centaur", "Epic Ships"],
		"Ra": ["Ptah", "rain", "anubite", "Shaduf"],
		"Isis": ["Bast", "ancestors", "sphinx", "Pyramidology"],
		"Set": ["Hathor", "tornado", "scarab", "Flood Control"],
		"Odin": ["Forseti", "great_hunt", "fenris", "Huntress Axe"],
		"Thor": ["Freya", "fimbulwinter", "valkyrie", "Forge"],
		"Loki": ["Hel", "spy", "mountain_giant", "Watchful Eyes"],
		"Kronos": ["Leto", "deconstruct", "automaton", "Behemoth Secrets"],
		"Oranos": ["Oceanus", "sky_passages", "argus", "Star Charts"],
		"Gaia": ["Rhea", "fertility", "dryad", "Hesperides"],
	}
	if table.has(major):
		return {"name": table[major][0], "power": table[major][1], "myth": table[major][2], "tech": table[major][3]}
	return {"name": "Athena", "power": "bolt", "myth": "minotaur", "tech": "Iron Mail"}

static func major_power(major: String) -> String:
	var table := {
		"Zeus": "bolt", "Hades": "gates", "Poseidon": "implosion",
		"Ra": "rain", "Isis": "ancestors", "Set": "tornado",
		"Odin": "great_hunt", "Thor": "fimbulwinter", "Loki": "spy",
		"Kronos": "deconstruct", "Oranos": "sky_passages", "Gaia": "fertility",
	}
	return table.get(major, "bolt")

static func powers() -> Dictionary:
	return {
		"bolt": {"name": "Bolt", "type": "damage", "amount": 250.0, "radius": 6.0, "desc": "A lightning bolt strikes the target area."},
		"gates": {"name": "Gates of Hades", "type": "spawn", "unit": "shade", "count": 6, "radius": 8.0, "desc": "Shades pour from the underworld."},
		"implosion": {"name": "Implosion", "type": "damage", "amount": 180.0, "radius": 9.0, "desc": "A collapsing vortex crushes nearby units."},
		"rain": {"name": "Rain", "type": "economy", "amount": 300.0, "radius": 0.0, "desc": "Rain boosts farms and grants food."},
		"ancestors": {"name": "Ancestors", "type": "spawn", "unit": "ancestor", "count": 5, "radius": 8.0, "desc": "Flying Ancestors aid you."},
		"tornado": {"name": "Tornado", "type": "tornado", "amount": 30.0, "radius": 5.0, "desc": "A devastating tornado roams the field."},
		"great_hunt": {"name": "Great Hunt", "type": "spawn", "unit": "fenris", "count": 4, "radius": 8.0, "desc": "Wolves hunt your enemies."},
		"fimbulwinter": {"name": "Fimbulwinter", "type": "freeze_economy", "amount": 0.5, "radius": 0.0, "desc": "A killing frost: gatherers work at half speed."},
		"spy": {"name": "Spy", "type": "reveal", "amount": 0.0, "radius": 0.0, "desc": "Ravens reveal the whole map."},
		"deconstruct": {"name": "Deconstruct", "type": "damage_building", "amount": 400.0, "radius": 7.0, "desc": "Unmake an enemy building."},
		"sky_passages": {"name": "Sky Passages", "type": "teleport_network", "amount": 0.0, "radius": 0.0, "desc": "Your units may travel between Sky Passages. For gameplay: instantly regroups your army at the target."},
		"fertility": {"name": "Fertility", "type": "economy", "amount": 250.0, "radius": 10.0, "desc": "Forests and farms flourish near your Town Center."},
		"meteor": {"name": "Meteor", "type": "damage", "amount": 350.0, "radius": 8.0, "desc": "A fiery meteor crashes down."},
		"earthquake": {"name": "Earthquake", "type": "damage_building", "amount": 300.0, "radius": 11.0, "desc": "The ground splits and buildings fall."},
		"frost": {"name": "Frost", "type": "freeze", "amount": 4.0, "radius": 9.0, "desc": "Freeze enemy units in place."},
		"bronze": {"name": "Bronze", "type": "buff_armor", "amount": 0.5, "radius": 12.0, "desc": "Turn your soldiers to bronze (+armor)."},
		"underworld": {"name": "Underworld Passage", "type": "teleport_network", "amount": 0.0, "radius": 0.0, "desc": "An underworld passage opens for your army."},
		"restoration": {"name": "Restoration", "type": "heal", "amount": 40.0, "radius": 14.0, "desc": "Heal all friendly units and buildings nearby."},
		"pestilence": {"name": "Pestilence", "type": "damage", "amount": 120.0, "radius": 9.0, "desc": "A swarm of rats spreads disease."},
		"gaia_forest": {"name": "Gaia Forest", "type": "forest", "amount": 0.0, "radius": 10.0, "desc": "A dense forest springs up."},
		"chaos": {"name": "Chaos", "type": "damage", "amount": 150.0, "radius": 7.0, "desc": "Lampades unleash chaos on the enemy."},
		"walking_woods": {"name": "Walking Woods", "type": "spawn", "unit": "dryad", "count": 3, "radius": 8.0, "desc": "Trees come alive to fight for you."},
	}

static func _u(id: String, nm: String, civ: String, cat: String, hp: float, atk: float, rng: float, spd: float, pop: int, food: float, wood: float, gold: float, favor: float, train: float, flags: Dictionary = {}) -> Dictionary:
	var d := {
		"id": id, "name": nm, "civ": civ, "cat": cat, "hp": hp, "atk": atk,
		"range": rng, "speed": spd, "pop": pop, "train": train,
		"cost": {"food": food, "wood": wood, "gold": gold, "favor": favor},
		"hero": false, "ship": false, "myth": false, "villager": false,
		"healer": false, "priest": false, "scout": false, "convertible": false,
		"scale": 1.0, "attack_rate": 1.2,
	}
	for k in flags.keys():
		d[k] = flags[k]
	return d

static func units() -> Dictionary:
	var u := {}
	# Villagers / civilians
	u["villager_greek"] = _u("villager_greek", "Villager", "greek", "civilian", 65, 4, 1.2, 3.2, 1, 50, 0, 0, 0, 12, {"villager": true})
	u["villager_egyptian"] = _u("villager_egyptian", "Laborer", "egyptian", "civilian", 65, 4, 1.2, 3.2, 1, 50, 0, 0, 0, 12, {"villager": true})
	u["villager_norse"] = _u("villager_norse", "Gatherer", "norse", "civilian", 70, 6, 1.2, 3.2, 1, 50, 0, 0, 0, 12, {"villager": true})
	u["dwarf"] = _u("dwarf", "Dwarf", "norse", "civilian", 85, 5, 1.2, 2.8, 1, 50, 0, 25, 0, 15, {"villager": true})
	u["citizen"] = _u("citizen", "Citizen", "atlantean", "civilian", 95, 6, 1.2, 3.4, 1, 75, 0, 25, 0, 20, {"villager": true, "convertible": true})
	# Infantry
	u["hoplite"] = _u("hoplite", "Hoplite", "greek", "infantry", 135, 8, 1.4, 3.4, 1, 40, 0, 30, 0, 14)
	u["spearman"] = _u("spearman", "Spearman", "egyptian", "infantry", 125, 7, 1.4, 3.4, 1, 40, 0, 30, 0, 14)
	u["axeman"] = _u("axeman", "Axeman", "egyptian", "infantry", 150, 10, 1.4, 3.6, 1, 50, 0, 20, 0, 15)
	u["throwing_axeman"] = _u("throwing_axeman", "Throwing Axeman", "norse", "infantry", 120, 7, 6.0, 3.6, 1, 45, 0, 35, 0, 16)
	u["ulmfsark"] = _u("ulmfsark", "Ulfsark", "norse", "infantry", 145, 9, 1.4, 3.8, 1, 50, 0, 25, 0, 15)
	u["murmillo"] = _u("murmillo", "Murmillo", "atlantean", "infantry", 155, 9, 1.4, 3.5, 1, 45, 0, 35, 0, 16, {"convertible": true})
	# Archers
	u["toxotes"] = _u("toxotes", "Toxotes", "greek", "archer", 85, 7, 9.0, 3.4, 1, 40, 0, 45, 0, 15)
	u["slinger"] = _u("slinger", "Slinger", "egyptian", "archer", 80, 6, 9.0, 3.4, 1, 35, 0, 40, 0, 14)
	u["arcus"] = _u("arcus", "Arcus", "atlantean", "archer", 95, 8, 9.0, 3.5, 1, 40, 0, 50, 0, 17, {"convertible": true})
	# Cavalry
	u["hippikon"] = _u("hippikon", "Hippikon", "greek", "cavalry", 170, 10, 1.6, 5.2, 2, 60, 0, 75, 0, 22)
	u["prodromos"] = _u("prodromos", "Prodromos", "greek", "cavalry", 140, 8, 1.6, 5.8, 2, 50, 0, 70, 0, 20)
	u["chariot"] = _u("chariot", "Chariot Archer", "egyptian", "cavalry", 150, 8, 8.0, 5.0, 2, 60, 0, 80, 0, 24)
	u["camelry"] = _u("camelry", "Camelry", "egyptian", "cavalry", 180, 11, 1.6, 5.0, 2, 70, 0, 90, 0, 24)
	u["raiding_cavalry"] = _u("raiding_cavalry", "Raiding Cavalry", "norse", "cavalry", 175, 11, 1.6, 5.4, 2, 65, 0, 80, 0, 22)
	u["jarl"] = _u("jarl", "Jarl", "norse", "cavalry", 230, 11, 1.6, 5.2, 3, 80, 0, 110, 0, 28)
	u["turma"] = _u("turma", "Turma", "atlantean", "cavalry", 165, 10, 1.6, 5.4, 2, 60, 0, 85, 0, 23, {"convertible": true})
	u["kataskopos"] = _u("kataskopos", "Kataskopos", "atlantean", "cavalry", 130, 6, 1.6, 6.2, 2, 50, 0, 65, 0, 20, {"scout": true, "convertible": true})
	# Siege
	u["ballista"] = _u("ballista", "Ballista", "greek", "siege", 120, 22, 11.0, 2.2, 2, 0, 80, 60, 0, 26)
	u["gastraphetes"] = _u("gastraphetes", "Gastraphetes", "greek", "siege", 100, 16, 10.0, 2.6, 1, 0, 60, 80, 0, 24)
	u["helepolis"] = _u("helepolis", "Helepolis", "greek", "siege", 320, 28, 8.0, 1.8, 4, 0, 160, 140, 0, 42, {"scale": 1.5})
	u["petrobollos"] = _u("petrobollos", "Petrobollos", "egyptian", "siege", 190, 30, 10.0, 2.0, 3, 0, 140, 120, 0, 36, {"scale": 1.3})
	u["catapult"] = _u("catapult", "Catapult", "egyptian", "siege", 170, 26, 10.0, 2.1, 3, 0, 120, 110, 0, 34)
	u["war_elephant"] = _u("war_elephant", "War Elephant", "egyptian", "cavalry", 420, 18, 1.8, 3.4, 5, 140, 0, 160, 0, 40, {"scale": 1.8})
	u["ram"] = _u("ram", "Ram", "norse", "siege", 300, 26, 1.8, 2.0, 3, 0, 180, 100, 0, 36, {"scale": 1.4})
	u["cheiroballistra"] = _u("cheiroballistra", "Cheiroballistra", "atlantean", "siege", 180, 20, 10.0, 2.7, 2, 0, 90, 110, 0, 28, {"scale": 1.2})
	# Heroes & special
	u["hero_greek"] = _u("hero_greek", "Theseus", "greek", "hero", 420, 18, 1.7, 3.8, 4, 0, 0, 200, 0, 30, {"hero": true})
	u["pharaoh"] = _u("pharaoh", "Pharaoh", "egyptian", "hero", 380, 14, 7.0, 3.6, 4, 0, 0, 200, 0, 30, {"hero": true, "priest": true})
	u["priest"] = _u("priest", "Priest", "egyptian", "hero", 160, 6, 7.0, 3.4, 1, 0, 0, 125, 0, 20, {"hero": true, "priest": true})
	u["hersir"] = _u("hersir", "Hersir", "norse", "hero", 430, 17, 1.6, 3.9, 4, 0, 0, 200, 0, 30, {"hero": true})
	u["oracle"] = _u("oracle", "Oracle", "atlantean", "hero", 150, 3, 5.0, 3.8, 1, 0, 0, 100, 0, 18, {"hero": true, "scout": true})
	u["valkyrie"] = _u("valkyrie", "Valkyrie", "norse", "myth", 260, 4, 6.0, 5.0, 3, 0, 0, 0, 5, 24, {"myth": true, "healer": true, "scale": 1.3})
	# Myth units
	u["minotaur"] = _u("minotaur", "Minotaur", "greek", "myth", 340, 16, 1.7, 4.0, 3, 0, 0, 0, 4, 22, {"myth": true, "scale": 1.35})
	u["cyclops"] = _u("cyclops", "Cyclops", "greek", "myth", 300, 20, 4.0, 3.2, 3, 0, 0, 0, 5, 24, {"myth": true, "scale": 1.4})
	u["hydra"] = _u("hydra", "Hydra", "greek", "myth", 360, 12, 5.0, 3.6, 4, 0, 0, 0, 6, 28, {"myth": true, "scale": 1.4})
	u["centaur"] = _u("centaur", "Centaur", "greek", "myth", 280, 15, 5.0, 5.2, 3, 0, 0, 0, 5, 24, {"myth": true, "scale": 1.3})
	u["nemean_lion"] = _u("nemean_lion", "Nemean Lion", "greek", "myth", 330, 15, 1.7, 4.4, 3, 0, 0, 0, 5, 24, {"myth": true, "scale": 1.3})
	u["colossus"] = _u("colossus", "Colossus", "greek", "myth", 900, 38, 2.0, 2.6, 6, 0, 0, 0, 20, 45, {"myth": true, "scale": 2.2})
	u["shade"] = _u("shade", "Shade", "greek", "myth", 140, 10, 1.6, 4.2, 2, 0, 0, 0, 3, 18, {"myth": true})
	u["ancestor"] = _u("ancestor", "Flying Ancestor", "egyptian", "myth", 180, 12, 6.0, 4.6, 2, 0, 0, 0, 4, 20, {"myth": true, "scale": 1.2})
	u["anubite"] = _u("anubite", "Anubite", "egyptian", "myth", 320, 15, 1.7, 4.2, 3, 0, 0, 0, 5, 24, {"myth": true, "scale": 1.35})
	u["scarab"] = _u("scarab", "Scarab", "egyptian", "myth", 300, 14, 1.6, 4.0, 3, 0, 0, 0, 5, 24, {"myth": true, "scale": 1.3})
	u["sphinx"] = _u("sphinx", "Sphinx", "egyptian", "myth", 340, 16, 6.0, 4.4, 4, 0, 0, 0, 6, 26, {"myth": true, "scale": 1.4})
	u["wadjet"] = _u("wadjet", "Wadjet", "egyptian", "myth", 200, 12, 7.0, 4.2, 2, 0, 0, 0, 4, 20, {"myth": true})
	u["fenris"] = _u("fenris", "Fenris Wolf", "norse", "myth", 300, 13, 1.7, 5.0, 3, 0, 0, 0, 4, 22, {"myth": true, "scale": 1.3})
	u["mountain_giant"] = _u("mountain_giant", "Mountain Giant", "norse", "myth", 520, 24, 1.9, 3.4, 4, 0, 0, 0, 8, 32, {"myth": true, "scale": 1.7})
	u["frost_giant"] = _u("frost_giant", "Frost Giant", "norse", "myth", 460, 20, 6.0, 3.6, 4, 0, 0, 0, 8, 30, {"myth": true, "scale": 1.6})
	u["fire_giant"] = _u("fire_giant", "Fire Giant", "norse", "myth", 500, 26, 6.0, 3.5, 4, 0, 0, 0, 8, 30, {"myth": true, "scale": 1.6})
	u["automaton"] = _u("automaton", "Automaton", "atlantean", "myth", 280, 14, 1.7, 4.0, 3, 0, 0, 0, 4, 22, {"myth": true, "scale": 1.3})
	u["argus"] = _u("argus", "Argus", "atlantean", "myth", 260, 16, 7.0, 4.4, 3, 0, 0, 0, 5, 24, {"myth": true, "scale": 1.25})
	u["behemoth"] = _u("behemoth", "Behemoth", "atlantean", "myth", 650, 34, 2.0, 3.0, 5, 0, 0, 0, 12, 38, {"myth": true, "scale": 1.9})
	u["lampades"] = _u("lampades", "Lampades", "atlantean", "myth", 220, 14, 7.0, 4.4, 3, 0, 0, 0, 5, 24, {"myth": true})
	u["dryad"] = _u("dryad", "Dryad", "atlantean", "myth", 180, 10, 5.0, 4.4, 2, 0, 0, 0, 3, 18, {"myth": true})
	u["roc"] = _u("roc", "Roc", "atlantean", "myth", 320, 8, 1.8, 6.0, 4, 0, 0, 0, 6, 26, {"myth": true, "scale": 1.8})
	u["phoenix"] = _u("phoenix", "Phoenix", "egyptian", "myth", 280, 18, 6.0, 4.8, 3, 0, 0, 0, 6, 26, {"myth": true, "scale": 1.4})
	u["caladria"] = _u("caladria", "Caladria", "atlantean", "myth", 150, 3, 6.0, 5.2, 2, 0, 0, 0, 3, 18, {"myth": true, "healer": true})
	u["stymphalian"] = _u("stymphalian", "Stymphalian Bird", "greek", "myth", 230, 15, 5.0, 5.4, 3, 0, 0, 0, 4, 22, {"myth": true})
	u["titan"] = _u("titan", "Titan", "atlantean", "myth", 2400, 90, 2.4, 3.0, 20, 0, 0, 0, 40, 60, {"myth": true, "scale": 3.2})
	# Ships
	u["ship_arrow"] = _u("ship_arrow", "Arrow Ship", "greek", "ship", 260, 12, 11.0, 4.2, 2, 0, 120, 80, 0, 26, {"ship": true, "scale": 1.6})
	u["ship_siege"] = _u("ship_siege", "Siege Ship", "greek", "ship", 340, 26, 9.0, 3.2, 3, 0, 160, 140, 0, 36, {"ship": true, "scale": 1.8})
	u["ship_hammer"] = _u("ship_hammer", "Hammer Ship", "norse", "ship", 380, 16, 2.0, 4.0, 3, 0, 140, 100, 0, 30, {"ship": true, "scale": 1.7})
	u["longboat"] = _u("longboat", "Longboat", "norse", "ship", 380, 16, 2.0, 4.4, 3, 0, 140, 100, 0, 30, {"ship": true, "scale": 1.7})
	u["fishing_boat"] = _u("fishing_boat", "Fishing Boat", "greek", "civilian", 120, 2, 1.5, 3.4, 1, 0, 75, 25, 0, 18, {"ship": true, "villager": true})
	u["man_owar"] = _u("man_owar", "Man O' War", "greek", "myth", 320, 18, 10.0, 3.6, 3, 0, 0, 0, 6, 26, {"myth": true, "ship": true, "scale": 1.6})
	u["servant"] = _u("servant", "Servant", "atlantean", "myth", 200, 8, 7.0, 4.0, 2, 0, 0, 0, 3, 20, {"myth": true, "ship": true, "healer": true})
	u["nereid"] = _u("nereid", "Nereid", "atlantean", "myth", 240, 14, 6.0, 4.6, 2, 0, 0, 0, 4, 22, {"myth": true, "ship": true})
	return u

static func buildings() -> Dictionary:
	var b := {}
	b["town_center"] = {"name": "Town Center", "hp": 1800.0, "pop": 15, "cost": {}, "radius": 4.2, "height": 3.2}
	b["house"] = {"name": "House", "hp": 350.0, "pop": 10, "cost": {"wood": 50.0}, "radius": 1.8, "height": 1.6}
	b["granary"] = {"name": "Granary", "hp": 500.0, "pop": 0, "cost": {"wood": 80.0}, "radius": 2.0, "height": 1.8}
	b["lumber_camp"] = {"name": "Lumber Camp", "hp": 500.0, "pop": 0, "cost": {"wood": 80.0}, "radius": 2.0, "height": 1.6}
	b["mining_camp"] = {"name": "Mining Camp", "hp": 500.0, "pop": 0, "cost": {"wood": 80.0}, "radius": 2.0, "height": 1.6}
	b["temple"] = {"name": "Temple", "hp": 800.0, "pop": 0, "cost": {"wood": 150.0, "gold": 100.0}, "radius": 2.6, "height": 2.6}
	b["market"] = {"name": "Market", "hp": 600.0, "pop": 0, "cost": {"wood": 150.0, "gold": 50.0}, "radius": 2.4, "height": 1.8}
	b["dock"] = {"name": "Dock", "hp": 700.0, "pop": 0, "cost": {"wood": 150.0}, "radius": 2.6, "height": 1.2}
	b["farm"] = {"name": "Farm", "hp": 150.0, "pop": 0, "cost": {"wood": 50.0}, "radius": 1.6, "height": 0.4}
	b["barracks"] = {"name": "Barracks", "hp": 900.0, "pop": 0, "cost": {"wood": 150.0, "gold": 50.0}, "radius": 2.6, "height": 2.0}
	b["archery"] = {"name": "Archery Range", "hp": 800.0, "pop": 0, "cost": {"wood": 150.0, "gold": 50.0}, "radius": 2.6, "height": 2.0}
	b["stable"] = {"name": "Stable", "hp": 850.0, "pop": 0, "cost": {"wood": 150.0, "gold": 50.0}, "radius": 2.8, "height": 1.8}
	b["siege_workshop"] = {"name": "Siege Workshop", "hp": 900.0, "pop": 0, "cost": {"wood": 200.0, "gold": 100.0}, "radius": 2.8, "height": 2.0}
	b["wall"] = {"name": "Wall", "hp": 1200.0, "pop": 0, "cost": {"wood": 0.0, "gold": 10.0}, "radius": 1.2, "height": 2.2}
	b["tower"] = {"name": "Watch Tower", "hp": 1100.0, "pop": 0, "cost": {"wood": 150.0, "gold": 100.0}, "radius": 1.8, "height": 3.4}
	b["armory"] = {"name": "Armory", "hp": 700.0, "pop": 0, "cost": {"wood": 100.0, "gold": 100.0}, "radius": 2.4, "height": 2.0}
	b["fortress"] = {"name": "Fortress", "hp": 1400.0, "pop": 0, "cost": {"wood": 150.0, "gold": 200.0}, "radius": 3.0, "height": 2.8}
	b["lighthouse"] = {"name": "Lighthouse", "hp": 700.0, "pop": 0, "cost": {"wood": 150.0, "gold": 100.0}, "radius": 1.8, "height": 3.6}
	b["mirror_tower"] = {"name": "Mirror Tower", "hp": 800.0, "pop": 0, "cost": {"wood": 150.0, "gold": 100.0}, "radius": 1.8, "height": 3.4}
	b["monument"] = {"name": "Monument", "hp": 600.0, "pop": 0, "cost": {"wood": 100.0, "gold": 100.0}, "radius": 2.0, "height": 3.0}
	b["wonder"] = {"name": "Wonder", "hp": 3000.0, "pop": 0, "cost": {"wood": 800.0, "gold": 800.0, "food": 400.0}, "radius": 4.0, "height": 4.5}
	b["sky_passage"] = {"name": "Sky Passage", "hp": 900.0, "pop": 0, "cost": {"favor": 20.0}, "radius": 2.2, "height": 2.4}
	b["titan_gate"] = {"name": "Titan Gate", "hp": 1500.0, "pop": 0, "cost": {"favor": 40.0, "gold": 200.0}, "radius": 3.2, "height": 3.6}
	b["settlement"] = {"name": "Settlement", "hp": 800.0, "pop": 0, "cost": {"wood": 300.0, "gold": 200.0}, "radius": 3.4, "height": 1.4}
	return b

static func techs() -> Array:
	return [
		{"id": "hand_axe", "name": "Hand Axe", "cost": {"food": 75.0, "wood": 75.0}, "desc": "Villagers gather wood faster."},
		{"id": "pick_axe", "name": "Pick Axe", "cost": {"food": 75.0, "wood": 75.0}, "desc": "Villagers gather gold faster."},
		{"id": "husbandry", "name": "Husbandry", "cost": {"food": 100.0}, "desc": "Hunt and herd food lasts longer."},
		{"id": "plow", "name": "Plow", "cost": {"food": 125.0, "wood": 50.0}, "desc": "Farming is faster."},
		{"id": "bronze_armor", "name": "Bronze Armor", "cost": {"gold": 150.0}, "desc": "Infantry take less damage."},
		{"id": "iron_mail", "name": "Iron Mail", "cost": {"gold": 250.0}, "desc": "Human units take less damage."},
		{"id": "bow_saw", "name": "Bow Saw", "cost": {"wood": 150.0, "gold": 50.0}, "desc": "Wood gathering greatly improved."},
		{"id": "beast_slayer", "name": "Beast Slayer", "cost": {"favor": 15.0}, "desc": "Greek unique units deal bonus damage to myth units."},
		{"id": "hands_of_pharaoh", "name": "Hands of the Pharaoh", "cost": {"favor": 10.0}, "desc": "Priests may pick up relics."},
		{"id": "axe_of_muspell", "name": "Axe of Muspell", "cost": {"gold": 200.0}, "desc": "Throwing Axemen deal bonus damage to flying units."},
		{"id": "heroic_fleet", "name": "Heroic Fleet", "cost": {"gold": 250.0, "favor": 10.0}, "desc": "Ships deal bonus damage to myth units."},
		{"id": "secrets_titans", "name": "Secrets of the Titans", "cost": {"favor": 25.0, "gold": 300.0}, "desc": "Unlock the Titan Gate (one Titan per player)."},
	]

static func ages() -> Array:
	return [
		{"name": "Archaic Age", "cost": {}},
		{"name": "Classical Age", "cost": {"food": 400.0, "favor": 10.0}},
		{"name": "Heroic Age", "cost": {"food": 800.0, "gold": 400.0, "favor": 15.0}},
		{"name": "Mythic Age", "cost": {"food": 1000.0, "gold": 600.0, "favor": 25.0}},
	]

static func random_maps() -> Array:
	return ["Arabia", "Archipelago", "Erebus", "Ghost Lake", "Gold Rush", "Highland", "Islands", "Mediterranean", "Migration", "Oasis", "Savannah", "Siberia", "Nile Shallows", "River Nile", "Anatolia", "Black Sea", "Marsh", "Mirkwood", "Tundra", "Vinlandsaga", "Watering Hole", "Yellow River", "Titanomachia", "MegaRandom", "Spiral", "Team Migration", "Jotunheim", "Painted Desert"]

static func ai_personalities() -> Array:
	return ["Balanced", "Aggressive", "Defensive", "Turtle", "Rusher", "Hunter", "Coward", "Psychopath", "Harvester", "Deathmatch"]

static func all_minor_gods() -> Array:
	# Minor gods offered when advancing an age, with the power and myth unit each
	# one grants. Names are the classical pantheons' own.
	return [
		{"name": "Athena", "civ": "greek", "power": "bolt", "myth": "minotaur", "tech": "iron_mail"},
		{"name": "Aphrodite", "civ": "greek", "power": "restoration", "myth": "nemean_lion", "tech": "beast_slayer"},
		{"name": "Hermes", "civ": "greek", "power": "sky_passages", "myth": "centaur", "tech": "heroic_fleet"},
		{"name": "Hephaestus", "civ": "greek", "power": "bronze", "myth": "colossus", "tech": "bronze_armor"},
		{"name": "Hera", "civ": "greek", "power": "implosion", "myth": "hydra", "tech": "iron_mail"},
		{"name": "Dionysus", "civ": "greek", "power": "chaos", "myth": "shade", "tech": "hands_of_pharaoh"},
		{"name": "Apollo", "civ": "greek", "power": "underworld", "myth": "stymphalian", "tech": "secrets_titans"},
		{"name": "Artemis", "civ": "greek", "power": "frost", "myth": "caladria", "tech": "bow_saw"},
		{"name": "Ares", "civ": "greek", "power": "meteor", "myth": "cyclops", "tech": "iron_mail"},
		{"name": "Ptah", "civ": "egyptian", "power": "rain", "myth": "anubite", "tech": "plow"},
		{"name": "Bast", "civ": "egyptian", "power": "ancestors", "myth": "sphinx", "tech": "husbandry"},
		{"name": "Thoth", "civ": "egyptian", "power": "spy", "myth": "wadjet", "tech": "hands_of_pharaoh"},
		{"name": "Hathor", "civ": "egyptian", "power": "tornado", "myth": "scarab", "tech": "pick_axe"},
		{"name": "Sekhmet", "civ": "egyptian", "power": "pestilence", "myth": "phoenix", "tech": "beast_slayer"},
		{"name": "Nephthys", "civ": "egyptian", "power": "underworld", "myth": "ancestor", "tech": "secrets_titans"},
		{"name": "Forseti", "civ": "norse", "power": "great_hunt", "myth": "fenris", "tech": "husbandry"},
		{"name": "Freya", "civ": "norse", "power": "fimbulwinter", "myth": "valkyrie", "tech": "hand_axe"},
		{"name": "Heimdall", "civ": "norse", "power": "spy", "myth": "frost_giant", "tech": "iron_mail"},
		{"name": "Skadi", "civ": "norse", "power": "frost", "myth": "fire_giant", "tech": "bow_saw"},
		{"name": "Baldr", "civ": "norse", "power": "restoration", "myth": "mountain_giant", "tech": "bronze_armor"},
		{"name": "Tyr", "civ": "norse", "power": "bronze", "myth": "titan", "tech": "axe_of_muspell"},
		{"name": "Hel", "civ": "norse", "power": "gates", "myth": "mountain_giant", "tech": "secrets_titans"},
		{"name": "Njord", "civ": "norse", "power": "rain", "myth": "valkyrie", "tech": "heroic_fleet"},
		{"name": "Leto", "civ": "atlantean", "power": "deconstruct", "myth": "automaton", "tech": "secrets_titans"},
		{"name": "Oceanus", "civ": "atlantean", "power": "sky_passages", "myth": "argus", "tech": "heroic_fleet"},
		{"name": "Rhea", "civ": "atlantean", "power": "fertility", "myth": "dryad", "tech": "plow"},
		{"name": "Hyperion", "civ": "atlantean", "power": "meteor", "myth": "behemoth", "tech": "iron_mail"},
		{"name": "Theia", "civ": "atlantean", "power": "chaos", "myth": "lampades", "tech": "bow_saw"},
		{"name": "Helios", "civ": "atlantean", "power": "restoration", "myth": "argus", "tech": "pick_axe"},
		{"name": "Atlas", "civ": "atlantean", "power": "walking_woods", "myth": "behemoth", "tech": "secrets_titans"},
	]

static func campaign_missions() -> Dictionary:
	return {
		"Fall of the Trident": ["Omens", "Consequences", "Scratching the Surface", "A Fine Plan", "Just Enough Rope", "I Hope This Works", "More Bandits", "Bad News", "Revelation", "Strangers", "The Lost Relic", "Light Sleeper", "Tug of War", "Isis, Hear My Plea", "Let's Go", "Good Advice", "The Jackal's Stronghold", "A Long Way From Home", "Watch That First Step", "Where They Belong", "Old Friends", "North", "The Dwarven Forge", "Not From Around Here", "Welcoming Committee", "Union", "The Well of Urd", "Beneath the Surface", "Unlikely Heroes", "All is Not Lost", "Welcome Back", "A Place in My Dreams"],
		"The Golden Gift": ["Brokk's Forge", "Eitri's Plan", "The Stolen Boar", "An Offering to Freyr"],
		"New Atlantis": ["A Lost People", "Atlantis Reborn", "Greetings from Greece", "Odin's Tower", "The Ancient Relics", "Mount Olympus", "Betrayal at Sikyos", "Cerberus", "Rampage", "Making Amends", "Atlantis Betrayed", "War of the Titans"],
	}

static func cheats() -> Dictionary:
	return {
		"ATM OF EREBUS": "gold1000", "JUNK FOOD NIGHT": "food1000", "TROJAN HORSE FOR SALE": "wood1000",
		"MOUNT OLYMPUS": "favor_full", "LAY OF THE LAND": "reveal", "UNCERTAINTY AND DOUBT": "hide_map",
		"IN DARKEST NIGHT": "night", "RED TIDE": "red_water", "SET ASCENDANT": "animals_minimap",
		"CHANNEL SURFING": "next_scenario", "THRILL OF VICTORY": "win", "DIVINE INTERVENTION": "reuse_power",
		"WRATH OF THE GODS": "wrath", "PANDORAS BOX": "pandora", "BAWK BAWK BOOM": "power_meteor",
		"FEAR THE FORAGE": "power_walking_woods", "GOATUNHEIM": "goats", "ISIS HEAR MY PLEA": "campaign_heroes",
		"O CANADA": "laser_bear", "TINES OF POWER": "forkboy", "WUV WOO": "hippo",
		"I WANT TEH MONKEYS!!!1!": "monkeys", "CONSIDER THE INTERNET": "slow_units",
		"LETS GO! NOW!": "fast_game", "L33T SUPA H4X0R": "fast_build", "MR.MONDAY": "ai_handicap",
		"ENGINEERED GRAIN": "more_food", "LETS GO!  NOW!": "fast_game",
	}
