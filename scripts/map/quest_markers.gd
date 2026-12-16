class_name QuestMarkers
extends RefCounted
## Where your active quests are, as "?" markers for the world map, compass and
## the world. Each quest names a "place" (see quest_log.gd). Most quests happen
## "somewhere around" a place, so the "?" sits a little off it with a search ring,
## like an open-world quest area. Your dropped pack ("@bag") is exact.

## Search ring around a quest area, in metres.
const SEARCH_RADIUS := 45.0
## Quests.State.ACTIVE (the autoload is reached by node so tests compile without it).
const QUEST_ACTIVE := 2
const GOLD := Color("f2c14e")


## Active quests with a place: [{id, title, pos (Vector3), radius (0 = exact)}].
## Ready quests are handed in at Base Camp, so they get no marker.
static func list(stages: MapStages, quests: Node, death_bag: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if quests == null:
		return out
	var active: Array = quests.call(&"tracked")
	for id: StringName in active:
		var q: Dictionary = quests.call(&"info", id)
		var place: String = q.get("place", "")
		if place == "" or int(quests.call(&"state", id)) != QUEST_ACTIVE:
			continue
		if place == "@bag":
			if death_bag.has("where"):
				out.append({"id": id, "title": q["title"], "pos": death_bag["where"], "radius": 0.0})
			continue
		var stage := stages.stage_named(place) if stages != null else null
		if stage == null:
			continue
		# A steady offset per quest, so the "?" doesn't jump around.
		var ang := float(hash(String(id)) % 628) / 100.0
		var off := Vector3(cos(ang), 0, sin(ang)) * SEARCH_RADIUS * 0.4
		out.append({"id": id, "title": q["title"], "pos": stage.global_position + off, "radius": SEARCH_RADIUS})
	return out
