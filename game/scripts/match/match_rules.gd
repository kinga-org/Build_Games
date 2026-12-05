class_name MatchRules
extends RefCounted
## Règles pures du match : phases, score, chrono. Aucun nœud.

enum Phase { KICKOFF, PLAYING, HALFTIME, FINISHED }

signal phase_changed(phase: Phase)
signal goal_scored(team: int)

var phase: Phase = Phase.KICKOFF
var half: int = 1
var score: Array[int] = [0, 0]
var kickoff_team: int = 0
var time_left: float = 0.0
var elapsed: float = 0.0

var _config: MatchConfig
var _first_kickoff_team: int = 0


func _init(config: MatchConfig, first_kickoff_team: int = 0) -> void:
	_config = config
	_first_kickoff_team = first_kickoff_team
	kickoff_team = first_kickoff_team
	time_left = config.half_duration_sec


func start_play() -> void:
	if phase == Phase.KICKOFF:
		_set_phase(Phase.PLAYING)


func tick(delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	elapsed += delta
	if _config.end_mode != MatchConfig.EndMode.TIME:
		return
	time_left = maxf(time_left - delta, 0.0)
	if time_left > 0.0:
		return
	if half == 1:
		kickoff_team = 1 - _first_kickoff_team
		_set_phase(Phase.HALFTIME)
	else:
		_set_phase(Phase.FINISHED)


func start_second_half() -> void:
	if phase != Phase.HALFTIME:
		return
	half = 2
	time_left = _config.half_duration_sec
	_set_phase(Phase.KICKOFF)


func register_goal(team: int) -> void:
	if phase != Phase.PLAYING:
		return
	score[team] += 1
	goal_scored.emit(team)
	kickoff_team = 1 - team
	if _config.end_mode == MatchConfig.EndMode.GOALS and score[team] >= _config.goals_to_win:
		_set_phase(Phase.FINISHED)
	else:
		_set_phase(Phase.KICKOFF)


func winner() -> int:
	if phase != Phase.FINISHED or score[0] == score[1]:
		return -1
	return 0 if score[0] > score[1] else 1


func display_time() -> float:
	return time_left if _config.end_mode == MatchConfig.EndMode.TIME else elapsed


func _set_phase(p: Phase) -> void:
	phase = p
	phase_changed.emit(p)
