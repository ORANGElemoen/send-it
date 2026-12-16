extends Node
## The game's first scene: sends everyone to the main menu. Start there picks
## Getting Started for new players and Base Camp for returning ones.

const MENU_SCENE := "res://scenes/main_menu.tscn"


func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
