class_name AIController
extends Node
## IA d'un joueur : se placer, aller au ballon, presser, passer, dribbler, tirer.

const DECISION_INTERVAL := 0.15
const TACKLE_CHANCE := 0.6
const HUMAN_REQUEST_WINDOW := 1.5
const HUMAN_OPEN_DIST := 25.0
const HUMAN_MARK_DIST := 3.0
const MIN_HOLD_TIME := 0.4
const ARRIVE_DIST := 0.4
const COVER_DIST := 3.0

var match_scene: MatchScene

var _timer := 0.0
var _target := Vector3.ZERO
var _has_target := false
var _sprint := false
var _held := 0.0

@onready var me: Footballer = get_parent()


func _ready() -> void:
	_timer = randf() * DECISION_INTERVAL


func _physics_process(delta: float) -> void:
	if match_scene == null or not match_scene.is_playing():
		me.drive(Vector3.ZERO, false, delta)
		_has_target = false
		return
	_held = _held + delta if me.has_ball() else 0.0
	_timer -= delta
	if _timer <= 0.0:
		_timer = DECISION_INTERVAL
		_decide()
	var dir := Vector3.ZERO
	if _has_target:
		var to := _target - me.global_position
		to.y = 0.0
		if to.length() > ARRIVE_DIST:
			dir = to.normalized() * clampf(to.length() / 1.5, 0.3, 1.0)
	me.drive(dir, _sprint, delta)
	me.try_pickup()


func _decide() -> void:
	if me.has_ball():
		_decide_with_ball()
		return
	var ball := match_scene.ball
	var carrier := ball.carrier as Footballer
	var bounds := match_scene.bounds
	if carrier != null and carrier.team == me.team:
		_go(match_scene.formations[me.team].home_position(me.slot, me.team, ball.global_position, bounds.half_length, bounds.half_width), false)
		return
	var team := match_scene.teammates_of(me)
	team.append(me)
	var positions: Array[Vector3] = []
	for f in team:
		positions.append(f.global_position)
	# Tout défenseur au contact du porteur adverse peut tenter un tacle.
	if carrier != null and me.global_position.distance_to(carrier.global_position) < Footballer.TACKLE_RANGE \
			and randf() < TACKLE_CHANCE:
		me.try_tackle()
	if team[AIDecision.closest_index(positions, ball.global_position)] == me:
		_go(ball.global_position + ball.linear_velocity * 0.3, true)
	elif carrier != null and team[AIDecision.second_closest_index(positions, ball.global_position)] == me:
		# Deuxième défenseur : se place entre le porteur et notre but.
		var own_goal := match_scene.attack_goal_center(1 - me.team)
		_go(AIDecision.cover_position(carrier.global_position, own_goal, COVER_DIST), true)
	else:
		_go(match_scene.formations[me.team].home_position(me.slot, me.team, ball.global_position, bounds.half_length, bounds.half_width), false)


func _decide_with_ball() -> void:
	var human := match_scene.human
	var human_mate := human != null and human != me and human.team == me.team
	if human_mate and match_scene.pass_request_age() < HUMAN_REQUEST_WINDOW:
		match_scene.clear_pass_request()
		me.pass_to(human)
		return
	if match_scene.kickoff_taker == me:
		# Engagement : la première action est une passe au coéquipier le plus proche.
		var mates_k := match_scene.teammates_of(me)
		var pos_k: Array[Vector3] = []
		for m in mates_k:
			pos_k.append(m.global_position)
		me.pass_to(mates_k[AIDecision.closest_index(pos_k, me.global_position)])
		return
	var goal := match_scene.attack_goal_center(me.team)
	var to_goal := goal - me.global_position
	to_goal.y = 0.0
	var opponents := match_scene.opponents_of(me)
	var nearest_opp: Footballer = null
	var pressure := INF
	for o in opponents:
		var d := o.global_position.distance_to(me.global_position)
		if d < pressure:
			pressure = d
			nearest_opp = o
	if to_goal.length() > AIDecision.SHOOT_DIST and _held < MIN_HOLD_TIME:
		_dribble(to_goal, nearest_opp, pressure)
		return
	var mates := match_scene.teammates_of(me)
	var positions: Array[Vector3] = []
	for m in mates:
		positions.append(m.global_position)
	var pass_idx := PassTargeting.pick_target(me.global_position, to_goal, positions)
	var human_open := human_mate and me.global_position.distance_to(human.global_position) < HUMAN_OPEN_DIST \
			and not _is_marked(human, opponents)
	match AIDecision.carrier_action(to_goal.length(), pressure, pass_idx >= 0, human_open, randf()):
		AIDecision.Action.SHOOT:
			var spread := match_scene.config.goal_width * 0.35
			var aim := goal + Vector3(0, 0, randf_range(-spread, spread)) - me.global_position
			me.shoot(aim, randf_range(0.7, 1.0))
		AIDecision.Action.PASS_TO_HUMAN:
			me.pass_to(human)
		AIDecision.Action.PASS:
			me.pass_to(mates[pass_idx])
		AIDecision.Action.DRIBBLE:
			_dribble(to_goal, nearest_opp, pressure)


func _dribble(to_goal: Vector3, nearest_opp: Footballer, pressure: float) -> void:
	var dir := to_goal.normalized()
	if nearest_opp != null and pressure < 4.0:
		var away := me.global_position - nearest_opp.global_position
		away.y = 0.0
		dir = (dir + away.normalized() * 0.6).normalized()
	# Le porteur ne sprinte pas : les défenseurs (qui sprintent) doivent pouvoir le rattraper.
	_go(me.global_position + dir * 3.0, false)
	if pressure < 2.0:
		me.dribble_burst()


func _is_marked(f: Footballer, opponents: Array[Footballer]) -> bool:
	for o in opponents:
		if o.global_position.distance_to(f.global_position) < HUMAN_MARK_DIST:
			return true
	return false


func _go(target: Vector3, sprint: bool) -> void:
	_target = target
	_has_target = true
	_sprint = sprint
