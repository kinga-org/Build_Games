extends SceneTree
## Smoke : comportement par poste.
## R1 : quand l'humain a le ballon, au moins 2 coéquipiers IA ont une ligne de passe libre vers lui.
## R2 : en défense, les défenseurs restent dans leur camp, les attaquants adverses dans notre tiers
## ne sont pas plus souvent libres qu'avec l'ancienne IA, et le match n'a pas plus de buts (IA contre IA).
## R2 mesure aussi la forme d'équipe : pas de mêlée autour du ballon, des possessions qui durent,
## peu de joueurs qui courent droit vers le ballon.

const MATCH := preload("res://scenes/match.tscn")
const R1_WAIT := 2.0
## Adversaires figés qui coupent les lignes de passe vers les positions de base (repère monde).
const R1_BLOCKERS: Array[Vector3] = [Vector3(3, 0, 1.8), Vector3(3, 0, -1.8), Vector3(9, 0, 3),
		Vector3(9, 0, -3), Vector3(12, 0, 0)]
const R1_MIN_OPTIONS := 2
const R2_MAX_SHARE := 0.01
const R2_LIMIT := 400.0
const R2_HALF := 60.0
## Un attaquant adverse dans notre tiers est « couvert » si un de nos joueurs est à moins de
## FREE_DIST, ou entre lui et notre but (x local plus petit) à moins de GOAL_SIDE_DIST. Sinon il est libre.
const FREE_DIST := 2.5
const GOAL_SIDE_DIST := 5.0
## Garde-fous (graine 42, 2 × 60 s), calés après le playtest n°3 où l'auteur a jugé « c'est mieux ».
## État validé : près du ballon 2,87 ; possession 1,46 s ; courent vers le ballon 38 % ;
## attaquants libres 34 % ; 11 buts. Ancienne mêlée (avant révision 2) : 3,96 ; 0,88 s ; 45 % ; 18–19 buts.
## Les seuils sont entre les deux : retomber dans la mêlée fait échouer le test.
const R2_MAX_GOALS := 18
const NEAR_DIST := 5.0
const R2_MAX_NEAR := 3.3
const R2_MIN_SPELL := 1.2
const R2_MAX_RUN_AT := 0.42
const R2_MAX_FREE_SHARE := 0.4

var _m: MatchScene
var _step := 0
var _t := 0.0
var _setup := false
var _samples := 0
var _violations := 0
var _def_samples := 0
var _free_samples := 0
var _third_samples := 0
var _frames := 0
var _near := 0
var _moving := 0
var _run_at := 0
var _changes := 0
var _last_team := -1
var _play_time := 0.0
## Tacles tentés par un joueur qui n'avait pas l'ordre de presser.
var _rogue_tackles := 0
var _tackles := 0
var _prev_cd := {}
var _prev_may_tackle := {}
var _prev_carrier: Footballer = null


func _initialize() -> void:
	seed(42)
	_new_match(true, 180.0)


func _new_match(with_human: bool, half: float) -> void:
	if _m != null:
		_m.queue_free()
	var c := MatchConfig.new()
	c.field_type = MatchConfig.FieldType.WALLS
	c.end_mode = MatchConfig.EndMode.TIME
	c.half_duration_sec = half
	_m = MATCH.instantiate()
	_m.config = c
	_m.human_controlled = with_human
	root.add_child(_m)
	_t = 0.0
	_setup = false


func _fail(msg: String) -> bool:
	print("SMOKE FAIL " + msg)
	quit(1)
	return true


func _physics_process(delta: float) -> bool:
	match _step:
		0:
			return _r1(delta)
		1:
			return _r2(delta)
	return false


func _r1(delta: float) -> bool:
	if not _m.is_playing():
		return false
	if not _setup:
		_setup = true
		# L'humain garde le ballon dans le camp adverse ; les adversaires restent figés.
		_m.human.global_position = Vector3(6, 0.02, 0)
		_m.ball.take(_m.human, 0)
		var k := 0
		for f in _m.players:
			if f.team == 1:
				f.global_position = R1_BLOCKERS[k] + Vector3(0, 0.02, 0)
				k += 1
				for child in f.get_children():
					if child is AIController:
						child.set_physics_process(false)
		return false
	_t += delta
	if _t < R1_WAIT:
		return false
	var opp: Array[Vector3] = []
	for f in _m.players:
		if f.team == 1:
			opp.append(f.global_position)
	var hp := _m.human.global_position
	var options := 0
	for f in _m.players:
		if f.team != 0 or f == _m.human:
			continue
		var d := f.global_position.distance_to(hp)
		if d >= 3.0 and d <= 12.0 and PassTargeting.lane_open(f.global_position, hp, opp):
			options += 1
	print("R1 options=%d" % options)
	if options < R1_MIN_OPTIONS:
		return _fail("R1 options=%d" % options)
	_step = 1
	_new_match(false, R2_HALF)
	return false


func _r2(delta: float) -> bool:
	_t += delta
	if _m.rules.phase == MatchRules.Phase.FINISHED:
		var share := float(_violations) / maxf(float(_samples), 1.0)
		var free_share := float(_free_samples) / maxf(float(_third_samples), 1.0)
		print("R2 samples=%d violations=%d share=%.3f free=%d/%d(third)/%d(def) free_share=%.3f score=%d-%d" % [
				_samples, _violations, share, _free_samples, _third_samples, _def_samples, free_share,
				_m.rules.score[0], _m.rules.score[1]])
		var near := float(_near) / maxf(_frames, 1)
		var spell := _play_time / maxf(_changes, 1)
		var run_at := float(_run_at) / maxf(_moving, 1)
		print("R2 shape near=%.2f spell=%.2fs run_at=%.2f" % [near, spell, run_at])
		print("R2 tackles=%d rogue=%d" % [_tackles, _rogue_tackles])
		if _rogue_tackles > 0:
			return _fail("R2 %d tacles sans ordre de presser" % _rogue_tackles)
		if share > R2_MAX_SHARE:
			return _fail("R2 share=%.3f" % share)
		if free_share > R2_MAX_FREE_SHARE:
			return _fail("R2 free_share=%.3f" % free_share)
		if near > R2_MAX_NEAR:
			return _fail("R2 near=%.2f" % near)
		if spell < R2_MIN_SPELL:
			return _fail("R2 spell=%.2f" % spell)
		if run_at > R2_MAX_RUN_AT:
			return _fail("R2 run_at=%.2f" % run_at)
		var goals: int = _m.rules.score[0] + _m.rules.score[1]
		if goals > R2_MAX_GOALS:
			return _fail("R2 goals=%d" % goals)
		print("SMOKE PASS")
		quit(0)
		return true
	if _t > R2_LIMIT:
		return _fail("R2 match non terminé")
	if not _m.is_playing():
		return false
	_shape(delta)
	_check_tackles()
	var carrier := _m.ball.carrier as Footballer
	if carrier == null:
		return false
	for f in _m.players:
		if f.team == carrier.team or f.line != Formation.Line.DEF:
			continue
		_samples += 1
		if TacticsContext.to_local(f.global_position, f.team).x > 0.5:
			_violations += 1
	# Attaquants adverses (hors porteur) dans le tiers de l'équipe qui défend.
	var defending := 1 - carrier.team
	var hl := _m.bounds.half_length
	_def_samples += 1
	var in_third := false
	for a in _m.players:
		if a.team != carrier.team or a == carrier:
			continue
		if TacticsContext.to_local(a.global_position, defending).x > -hl / 3.0:
			continue
		if not in_third:
			in_third = true
			_third_samples += 1
		var covered := false
		var ax := TacticsContext.to_local(a.global_position, defending).x
		for d in _m.players:
			if d.team != defending:
				continue
			var dist := d.global_position.distance_to(a.global_position)
			var goal_side := TacticsContext.to_local(d.global_position, defending).x < ax
			if dist < FREE_DIST or (goal_side and dist < GOAL_SIDE_DIST):
				covered = true
				break
		if not covered:
			_free_samples += 1
			break
	return false


## Mesures de forme d'équipe, à chaque frame de jeu.
func _shape(delta: float) -> void:
	_frames += 1
	_play_time += delta
	var b := _m.ball.global_position
	var carrier := _m.ball.carrier as Footballer
	if carrier != null:
		if _last_team != -1 and carrier.team != _last_team:
			_changes += 1
		_last_team = carrier.team
	for f in _m.players:
		if f == carrier:
			continue
		if f.global_position.distance_to(b) < NEAR_DIST:
			_near += 1
		var v := Vector3(f.velocity.x, 0, f.velocity.z)
		if v.length() > 3.0:
			_moving += 1
			var to := b - f.global_position
			to.y = 0
			if to.length() > 1.0 and v.normalized().dot(to.normalized()) > 0.8:
				_run_at += 1


## Seul le presseur (ordre `tackle`) a le droit de tacler. Un tacle tenté se voit au saut de
## `tackle_cooldown` ; le porteur qui perd le ballon reçoit aussi une recharge, on l'exclut.
## L'ordre peut dater de la frame précédente (ordre de passage des scripts), d'où les deux frames.
func _check_tackles() -> void:
	var carrier := _m.ball.carrier as Footballer
	for f in _m.players:
		var cached := _m.cached_orders(f.team)
		var order = cached[f.slot] if f.slot < cached.size() else null
		var may := order != null and (order as TeamTactics.Order).tackle
		if f.tackle_cooldown > float(_prev_cd.get(f, 0.0)) + 0.01 and f != _prev_carrier:
			_tackles += 1
			if not may and not _prev_may_tackle.get(f, false):
				_rogue_tackles += 1
		_prev_cd[f] = f.tackle_cooldown
		_prev_may_tackle[f] = may
	_prev_carrier = carrier
