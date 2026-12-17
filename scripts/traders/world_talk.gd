class_name WorldTalk
extends RefCounted
## What the people out on the map say, in the same talk card as Base Camp
## (DialogueBox). Traders greet you and open their buying screen; resting
## climbers hand out random tips. CampDialogue.node() forwards their ids here.

## Tips anyone out here might pass on, on top of their own.
const GENERAL_TIPS: Array[String] = [
	"Bare rock burns your grip. Coloured holds and ledges give it back.",
	"Rest on a wide ledge and your grip comes back. Don't hang around on the wall.",
	"Hold the button to use food or a bandage: tapping only hints.",
	"Liquid chalk and chalk buckets give you spare grip rings. Save them for the crux.",
	"Pitons stop a fall. One in before the hard part is worth the weight.",
	"Cash in your pack is lost if you go down. The chalk pouch keeps it safe.",
	"Your pouch is always safe, even if you go down. Put the good stuff there.",
	"Heavy pack, tired arms. Drop the junk before you climb.",
	"A closing storm is coming for the canyon. Don't leave the summit until late.",
	"Caves are pitch black. Bring a headlamp and spare batteries.",
	"Rivals race you to the top. A late start on the route can still win if you climb clean.",
	"Fall too far and you go down. Your pack waits where you fell, marked by a light.",
	"Only one of the three summit towers is the way out each run: the one with orange smoke.",
	"The shuttle driver will take you home for a few Bolts if you've had enough.",
]

## Extra tips per resting climber (their own list in WorldTraders comes first).
const EXTRA_TIPS := {
	"tess": ["Look for the teal holds. They save the most grip.", "Slabs are about balance. Take small steps and stay calm."],
	"finn": ["Trade the big finds up high, the prices are better.", "Roofs eat grip fast. Plan a rest before one."],
	"ida": ["Listen for rivals above you. Rocks coming down means somebody's close.", "Keep a bandage in a belt slot for a bad fall."],
	"otto": ["Check the sky before the summit push. The storm doesn't wait.", "Dynos look scary, but the leap is forgiving if you commit."],
}

const CAMPER_GREETINGS: Array[String] = [
	"Hey, climber. Pull up a rock. Resting my arms.",
	"Take a breather. The wall isn't going anywhere.",
	"Good to see a friendly face out here.",
]

static var _last_tip := ""


static func def_for(npc_id: StringName) -> Dictionary:
	for d: Dictionary in WorldTraders.TRADERS + WorldTraders.CAMPERS:
		if StringName(d["id"]) == npc_id:
			return d
	return {}


static func knows(npc_id: StringName) -> bool:
	return not def_for(npc_id).is_empty()


static func node(npc_id: StringName, id: String) -> Dictionary:
	var def := def_for(npc_id)
	var trades := bool(def.get("trades", false))
	match id:
		"tip":
			return {"text": next_tip(npc_id), "choices": [
				{"text": "Another tip?", "next": "tip"},
				{"text": "Back", "next": "start"},
			]}
	var choices: Array = []
	var text := CAMPER_GREETINGS[absi(String(npc_id).hash()) % CAMPER_GREETINGS.size()]
	if trades:
		text = _quote(str(def.get("greeting", "Got something to sell?")))
		choices.append({"text": "What are you buying?", "next": "", "action": "shop"})
		choices.append({"text": "Any advice?", "next": "tip"})
	else:
		choices.append({"text": "Got any tips?", "next": "tip"})
	choices.append({"text": "See you.", "next": ""})
	return {"text": text, "choices": choices}


## A random tip for this person: their own, the extras, then the shared ones.
## Never the same one twice in a row.
static func next_tip(npc_id: StringName) -> String:
	var pool: Array[String] = []
	for t in WorldTalk.def_for(npc_id).get("tips", []):
		pool.append(str(t))
	for t in EXTRA_TIPS.get(String(npc_id), []):
		pool.append(str(t))
	pool.append_array(GENERAL_TIPS)
	var pick := pool[randi() % pool.size()]
	var guard := 0
	while pick == _last_tip and guard < 10:
		pick = pool[randi() % pool.size()]
		guard += 1
	_last_tip = pick
	return pick


## `Bram: "Food..."` becomes `Food...` (the card already shows who is talking).
static func _quote(line: String) -> String:
	var a := line.find("\"")
	var b := line.rfind("\"")
	return line.substr(a + 1, b - a - 1) if a >= 0 and b > a else line
