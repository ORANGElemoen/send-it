class_name DuelPost
extends Node3D
## The "Challenge to a race" prompt that follows a rival waiting at the foot of a route:
## press E next to it and the countdown starts. It is a stand-in for a player-to-player
## challenge: a human rival would get the same prompt and an accept/decline.

var bot: RivalBot
var world: Node


func _ready() -> void:
	add_to_group(&"interactables")


func _process(_delta: float) -> void:
	if bot != null and is_instance_valid(bot.body):
		global_position = bot.body.global_position


func can_interact() -> bool:
	return bot != null and world != null and bool(world.call(&"can_challenge", bot))


func interact_prompt() -> String:
	return "Challenge to a race: %s" % bot.route_name


func interact_range() -> float:
	return 2.6


func interact_tap(_who: Node3D, _screen: Node) -> void:
	if can_interact():
		world.call(&"start_duel", bot)
