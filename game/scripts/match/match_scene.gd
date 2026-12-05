class_name MatchScene
extends Node3D
## Orchestre un match : construit terrain et joueurs, applique les règles, gère engagements,
## buts, sorties et mi-temps.

signal score_changed(score: Array[int])
signal message(key: String)
signal match_finished(winner: int)

const FOOTBALLER := preload("res://scenes/footballer.tscn")
const BALL := preload("res://scenes/ball.tscn")
const PAUSE_AFTER_GOAL := 2.0
const PAUSE_HALFTIME := 2.0
const KICKOFF_DELAY := 1.5

var config: MatchConfig
@export var human_controlled := true

var rules: MatchRules
var bounds: FieldBounds
var ball: Ball
var players: Array[Footballer] = []
## Formation de chaque équipe.
var formations: Array[Formation] = []
var human: Footballer
var camera: MatchCamera
var human_controller: HumanController
## Joueur qui engage ; remis à null dès que le ballon change de porteur.
var kickoff_taker: Footballer

## Temps de jeu écoulé (n'avance qu'en PLAYING).
var match_clock := 0.0

var _possession_since := 0.0
var _possession_team := -1
var _orders_cache: Array = [[], []]
var _orders_frame: Array[int] = [-1, -1]
var _prev_ball := Vector3.ZERO
var _wait := 0.0
var _pending := Callable()
var _pass_request_msec := -1


func _ready() -> void:
	if config == null:
		var game := get_node_or_null("/root/Game")
		config = game.pending_config if game != null and game.pending_config != null else MatchConfig.new()
	bounds = FieldBounds.new(config)
	rules = MatchRules.new(config, 0)
	FieldBuilder.build(self, config)
	ball = BALL.instantiate()
	if config.field_type == MatchConfig.FieldType.WALLS:
		ball.carry_bounds = bounds
	add_child(ball)
	for team in 2:
		var formation := Formation.preset(config.team_formations[team])
		formations.append(formation)
		# Ton perso occupe le poste d'attaquant (premier FWD de l'équipe 0).
		var human_slot := formation.first_slot(Formation.Line.FWD)
		for slot in formation.size():
			var f: Footballer = FOOTBALLER.instantiate()
			f.team = team
			f.slot = slot
			f.line = formation.line_of(slot)
			f.stats = PlayerStats.new()
			f.ball = ball
			f.position = formation.kickoff_position(slot, team, bounds.half_length, bounds.half_width)
			add_child(f)
			players.append(f)
			if human_controlled and team == 0 and slot == maxi(human_slot, 0):
				human = f
	if human != null:
		camera = MatchCamera.new()
		camera.target = human
		add_child(camera)
		human_controller = HumanController.new()
		human_controller.camera = camera
		human_controller.teammates = teammates_of(human)
		human_controller.opponents = opponents_of(human)
		human_controller.enabled = false
		human.add_child(human_controller)
		human.pass_requested.connect(_on_pass_requested)
	else:
		var spectator := Camera3D.new()
		add_child(spectator)
		spectator.position = Vector3(0, 24, 20)
		spectator.look_at_from_position(spectator.position, Vector3.ZERO)
		spectator.current = true
	for f in players:
		if f != human:
			var ai := AIController.new()
			ai.match_scene = self
			f.add_child(ai)
	rules.phase_changed.connect(_on_phase_changed)
	ball.possession_changed.connect(func(c: Node3D) -> void:
		if c != kickoff_taker:
			kickoff_taker = null
		var carrier := c as Footballer
		if carrier != null:
			_possession_since = TacticsContext.loss_clock_start(_possession_since, _possession_team,
					carrier.team, match_clock)
			_possession_team = carrier.team)
	_reset_kickoff()


func _physics_process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0 and _pending.is_valid():
			var cb := _pending
			_pending = Callable()
			cb.call()
	if human_controller != null:
		# Comme les bots, l'humain est figé hors du jeu (engagement, pause après but, mi-temps, fin).
		human_controller.enabled = is_playing()
	var pos := ball.global_position
	if rules.phase == MatchRules.Phase.PLAYING:
		match_clock += delta
		# Ordre important : le but est vérifié avant le chrono (un but à la dernière frame compte).
		var scorer := bounds.goal_scored_by(_prev_ball, pos)
		if scorer >= 0:
			message.emit("MSG_GOAL")
			rules.register_goal(scorer)
			score_changed.emit(rules.score)
			if rules.phase != MatchRules.Phase.FINISHED:
				_after(PAUSE_AFTER_GOAL, _reset_kickoff)
		else:
			var kind := bounds.out_kind(pos)
			if kind != FieldBounds.Out.NONE:
				_restart_after_out(pos, kind)
			rules.tick(delta)
	_prev_ball = ball.global_position


## Vrai quand les joueurs peuvent bouger (jeu en cours, pas de pause d'engagement).
func is_playing() -> bool:
	return rules.phase == MatchRules.Phase.PLAYING


func teammates_of(f: Footballer) -> Array[Footballer]:
	var out: Array[Footballer] = []
	for p in players:
		if p != f and p.team == f.team:
			out.append(p)
	return out


func opponents_of(f: Footballer) -> Array[Footballer]:
	var out: Array[Footballer] = []
	for p in players:
		if p.team != f.team:
			out.append(p)
	return out


func attack_goal_center(team: int) -> Vector3:
	return Vector3(bounds.half_length if team == 0 else -bounds.half_length, 0.0, 0.0)


## Vue tactique d'une équipe, en repère local (voir TacticsContext).
func tactics_context(team: int) -> TacticsContext:
	var c := TacticsContext.new()
	c.half_length = bounds.half_length
	c.half_width = bounds.half_width
	var carrier := ball.carrier as Footballer
	var carrier_team := carrier.team if carrier != null else -1
	c.phase = TacticsContext.phase_for(team, carrier_team, ball.last_touch_team, ball.linear_velocity.length())
	c.ball = TacticsContext.to_local(ball.global_position, team)
	c.ball_velocity = TacticsContext.to_local(ball.linear_velocity, team)
	c.ball_velocity.y = 0.0
	c.carrier = TacticsContext.to_local(carrier.global_position, team) if carrier != null else c.ball
	var formation := formations[team]
	for f in players:
		if f.team == team:
			if f == carrier:
				c.carrier_index = c.mates.size()
			c.mates.append(TacticsContext.to_local(f.global_position, team))
			c.lines.append(f.line)
			c.sides.append(formation.side_of(f.slot))
			c.bases.append(formation.base_position(f.slot, 0, bounds.half_length, bounds.half_width))
			c.ai.append(f != human)
		else:
			c.opponents.append(TacticsContext.to_local(f.global_position, team))
	c.since_loss = match_clock - _possession_since if c.phase == TacticsContext.Phase.DEFEND else 0.0
	return c


## Ordres de l'équipe (un par poste, index = slot, repère local) ; calculés une fois par frame physique.
func team_orders(team: int) -> Array:
	var frame := Engine.get_physics_frames()
	if _orders_frame[team] != frame:
		_orders_frame[team] = frame
		var ctx := tactics_context(team)
		# Les cibles de la frame précédente servent à garder les points de démarquage stables.
		var previous: Array = _orders_cache[team]
		for i in ctx.mates.size():
			var o = previous[i] if i < previous.size() else null
			ctx.prev_targets.append((o as TeamTactics.Order).target if o != null else Vector3.INF)
		_orders_cache[team] = TeamTactics.orders(ctx)
	return _orders_cache[team]


## Secondes depuis la dernière demande de passe de l'humain (INF si aucune en attente).
func pass_request_age() -> float:
	if _pass_request_msec < 0:
		return INF
	return (Time.get_ticks_msec() - _pass_request_msec) / 1000.0


func clear_pass_request() -> void:
	_pass_request_msec = -1


func _on_pass_requested(_by: Footballer) -> void:
	_pass_request_msec = Time.get_ticks_msec()


func _on_phase_changed(phase: MatchRules.Phase) -> void:
	match phase:
		MatchRules.Phase.HALFTIME:
			message.emit("MSG_HALFTIME")
			_after(PAUSE_HALFTIME, func() -> void:
				rules.start_second_half()
				_reset_kickoff())
		MatchRules.Phase.FINISHED:
			message.emit("MSG_FULLTIME")
			match_finished.emit(rules.winner())


func _reset_kickoff() -> void:
	clear_pass_request()
	ball.drop_at(Vector3(0, FieldBounds.BALL_RADIUS, 0))
	for f in players:
		_place(f, formations[f.team].kickoff_position(f.slot, f.team, bounds.half_length, bounds.half_width))
	var team := rules.kickoff_team
	var kicker: Footballer = human if human != null and human.team == team else _closest_of_team(team, Vector3.ZERO)
	var side := 1.0 if team == 0 else -1.0
	_place(kicker, Vector3(-side * 0.6, 0, 0))
	ball.take(kicker, team)
	kickoff_taker = kicker
	message.emit("MSG_KICKOFF")
	_after(KICKOFF_DELAY, rules.start_play)


func _restart_after_out(pos: Vector3, kind: FieldBounds.Out) -> void:
	var restart := bounds.restart_position(pos, kind)
	var team := 0 if ball.last_touch_team == 1 else 1
	if ball.last_touch_team < 0:
		team = 0
	var taker := _closest_of_team(team, restart)
	ball.drop_at(restart)
	# Le preneur se place derrière le ballon, face au terrain.
	var inward := (Vector3(0, 0, 0) - restart)
	inward.y = 0.0
	inward = inward.normalized()
	_place(taker, restart - inward * Ball.CARRY_DISTANCE)
	taker.facing = inward
	ball.take(taker, team)
	_prev_ball = ball.global_position


func _closest_of_team(team: int, point: Vector3) -> Footballer:
	var candidates: Array[Footballer] = []
	var positions: Array[Vector3] = []
	for f in players:
		if f.team == team:
			candidates.append(f)
			positions.append(f.global_position)
	return candidates[AIDecision.closest_index(positions, point)]


func _place(f: Footballer, pos: Vector3) -> void:
	f.global_position = Vector3(pos.x, 0.02, pos.z)
	f.velocity = Vector3.ZERO
	f.facing = Vector3(1, 0, 0) if f.team == 0 else Vector3(-1, 0, 0)


func _after(seconds: float, cb: Callable) -> void:
	_wait = seconds
	_pending = cb
