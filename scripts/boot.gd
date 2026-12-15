extends Node
## The game's first scene: new players go to Getting Started, returning
## players straight to Base Camp.

const TUTORIAL_SCENE := "res://scenes/getting_started.tscn"
const BASE_CAMP_SCENE := "res://scenes/base_camp.tscn"


func _ready() -> void:
	var next := BASE_CAMP_SCENE if TutorialProgress.is_done() else TUTORIAL_SCENE
	get_tree().change_scene_to_file.call_deferred(next)
