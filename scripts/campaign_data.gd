class_name CampaignData
extends RefCounted

# Mission structure for both campaigns. Mission names come from GameData so every
# original scenario exists; each one gets objectives, a starting force and enemy
# camps. Cinematics are text/subtitle cards (no third-party video is used).

const CINEMATIC_LINES := [
	"The gods watch as your people set out.",
	"An old enemy stirs beyond the hills.",
	"Take what is yours, and hold it.",
	"Every age demands its price.",
]

static func campaigns() -> Array:
	return ["Fall of the Trident", "The Golden Gift", "New Atlantis"]

static func mission(campaign: String, index: int) -> Dictionary:
	var lists: Dictionary = GameData.campaign_missions()
	var names: Array = lists.get(campaign, [])
	if names.is_empty():
		return {}
	var idx: int = clampi(index, 0, names.size() - 1)
	var name := str(names[idx])
	var civ := "greek"
	var god := "Zeus"
	if campaign == "New Atlantis":
		civ = "atlantean"
		god = "Kronos"
	elif campaign == "The Golden Gift":
		civ = "norse"
		god = "Thor"
	# Objectives rotate so every mission type is played, matching the originals'
	# mix of conquest, survival and objective missions.
	var win := "destroy"
	if idx % 7 == 5:
		win = "survive"
	elif idx % 9 == 4:
		win = "reach"
	var survive_time := 300.0 + 30.0 * float(idx % 5)
	var objectives: Array = []
	match win:
		"destroy":
			objectives = ["Destroy the enemy Town Center", "Keep your Town Center standing"]
		"survive":
			objectives = ["Survive for %d minutes" % int(survive_time / 60.0), "Keep your Town Center standing"]
		"reach":
			objectives = ["Reach the marked location", "Keep your hero alive"]
	var enemy_count := 1 + int(idx / 10)
	if campaign == "New Atlantis":
		enemy_count += 1
	var start_res := {
		"food": 600.0 + 60.0 * float(idx % 4),
		"wood": 600.0 + 80.0 * float(idx % 3),
		"gold": 400.0 + 50.0 * float(idx % 5),
		"favor": 20.0,
	}
	return {
		"name": name,
		"index": idx,
		"campaign": campaign,
		"civ": civ,
		"god": god,
		"win": win,
		"time": survive_time,
		"objectives": objectives,
		"start_units": ["villager", "villager", "villager", "hoplite", "toxotes"],
		"start_res": start_res,
		"enemies": enemy_count,
		"civ_pool": ["greek", "egyptian", "norse", "atlantean"],
		"intro": cinematic(campaign, idx),
	}

static func cinematic(campaign: String, index: int) -> Array:
	var name := ""
	var lists: Dictionary = GameData.campaign_missions()
	var names: Array = lists.get(campaign, [])
	if index >= 0 and index < names.size():
		name = str(names[index])
	var lines: Array = []
	lines.append("%s" % name)
	lines.append(str(CINEMATIC_LINES[index % CINEMATIC_LINES.size()]))
	if index + 1 < CINEMATIC_LINES.size():
		lines.append(str(CINEMATIC_LINES[(index + 1) % CINEMATIC_LINES.size()]))
	lines.append("Objective: %s" % ("destroy the enemy" if index % 3 != 2 else "hold the line"))
	return lines

static func mission_count(campaign: String) -> int:
	var lists: Dictionary = GameData.campaign_missions()
	var names: Array = lists.get(campaign, [])
	return names.size()

static func next_campaign(campaign: String) -> String:
	var list := campaigns()
	var i := list.find(campaign)
	if i < 0 or i + 1 >= list.size():
		return ""
	return str(list[i + 1])
