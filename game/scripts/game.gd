extends Node
## Autoload "Game" : garde la config du prochain match et gère la navigation.

const MATCH_SCENE := "res://scenes/match.tscn"
const MENU_SCENE := "res://scenes/ui/pre_match.tscn"

var pending_config: MatchConfig


func start_match(config: MatchConfig) -> void:
	pending_config = config
	get_tree().paused = false
	get_tree().change_scene_to_file(MATCH_SCENE)


func go_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)
