class_name MatchConfig
extends Resource
## Réglages d'un match : mode de fin, durée, type de terrain, dimensions.

enum EndMode { TIME, GOALS }
enum FieldType { WALLS, LINES }

@export var end_mode: EndMode = EndMode.TIME
@export var half_duration_sec: float = 180.0
@export var goals_to_win: int = 3
@export var field_type: FieldType = FieldType.WALLS
@export var field_length: float = 40.0
@export var field_width: float = 20.0
@export var goal_width: float = 2.5
@export var goal_height: float = 1.0
@export var players_per_team: int = 5
## Formation de chaque équipe (nom de préréglage de Formation).
@export var team_formations: PackedStringArray = ["2-2-1", "2-2-1"]


static func from_choices(p_end_mode: EndMode, minutes: int, goals: int, p_field_type: FieldType) -> MatchConfig:
	var c := MatchConfig.new()
	c.end_mode = p_end_mode
	c.half_duration_sec = minutes * 60.0
	c.goals_to_win = goals
	c.field_type = p_field_type
	return c
