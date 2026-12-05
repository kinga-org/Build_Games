class_name AIController
extends Node
## IA d'un joueur : se placer, aller au ballon, presser, passer, dribbler, tirer.

const DECISION_INTERVAL := 0.15
const TACKLE_CHANCE := 0.6
const HUMAN_REQUEST_WINDOW := 1.5
## Vitesse (m/s) vers le but adverse au-delà de laquelle l'humain « fait un appel ».
const HUMAN_RUN_SPEED := 2.0
const MIN_HOLD_TIME := 0.4
const ARRIVE_DIST := 0.4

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
	# Placement selon le poste : l'ordre vient de la tactique d'équipe.
	var order = match_scene.team_orders(me.team)[me.slot]
	if order == null:
		return
	var o := order as TeamTactics.Order
	_go(TacticsContext.to_local(o.target, me.team), o.sprint)
	# Seul le presseur tacle (sinon tout le monde se jette et le ballon change de pied sans arrêt).
	var carrier := match_scene.ball.carrier as Footballer
	if o.tackle and carrier != null and carrier.team != me.team \
			and me.global_position.distance_to(carrier.global_position) < Footballer.TACKLE_RANGE \
			and randf() < TACKLE_CHANCE:
		me.try_tackle()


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
	var leads: Array[Vector3] = []
	for m in mates:
		positions.append(m.global_position)
		var dist := Vector2(m.global_position.x - me.global_position.x, m.global_position.z - me.global_position.z).length()
		leads.append(PassTargeting.lead_position(me.global_position, m.global_position, m.velocity,
				PassTargeting.pass_speed(dist)))
	var opp_pos: Array[Vector3] = []
	for o in opponents:
		opp_pos.append(o.global_position)
	# L'humain qui fait un appel (court vers le but adverse) est servi en priorité.
	var prefer := -1
	if human_mate and Vector3(human.velocity.x, 0.0, human.velocity.z).dot(to_goal.normalized()) > HUMAN_RUN_SPEED:
		prefer = mates.find(human)
	var pass_idx := AIDecision.choose_pass(me.global_position, to_goal, positions, opp_pos, prefer, leads)
	var human_open := false
	if human_mate:
		var h := mates.find(human)
		var hd := positions[h].distance_to(me.global_position)
		human_open = hd >= AIDecision.PASS_MIN_DIST and hd <= AIDecision.PASS_MAX_DIST \
				and AIDecision.receiver_open(me.global_position, positions[h], leads[h], opp_pos)
	var gain := 0.0
	if pass_idx != -1:
		gain = (positions[pass_idx] - me.global_position).dot(to_goal.normalized())
	var shot_open := PassTargeting.lane_open(me.global_position, goal, opp_pos, AIDecision.SHOT_CLEARANCE)
	match AIDecision.carrier_action(to_goal.length(), pressure, pass_idx >= 0, human_open, randf(), gain, shot_open):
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
	if nearest_opp != null:
		dir = AIDecision.dribble_dir(to_goal, me.global_position, nearest_opp.global_position)
	# Le porteur ne sprinte pas : les défenseurs (qui sprintent) doivent pouvoir le rattraper.
	_go(me.global_position + dir * 3.0, false)
	if pressure < 2.0:
		me.dribble_burst()


func _go(target: Vector3, sprint: bool) -> void:
	_target = target
	_has_target = true
	_sprint = sprint
