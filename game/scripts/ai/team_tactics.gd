class_name TeamTactics
extends RefCounted
## Ordres de placement de toute une équipe, selon le poste de chacun et la phase de jeu.
## Tout est en repère local (voir TacticsContext).

## Ordre d'un joueur : où aller, et s'il sprinte.
class Order:
	var target: Vector3
	var sprint: bool
	## Seul le presseur a le droit de tacler.
	var tackle := false

	func _init(t: Vector3, s: bool) -> void:
		target = t
		sprint = s


## Un défenseur sans ballon ne dépasse jamais ce x (juste avant la ligne médiane).
const DEF_MAX_X := -0.5
const DEF_GAP_DEFEND := 9.0
const DEF_GAP_ATTACK := 8.0
const MARK_GAP := 1.5
## Le couvreur reste à cette distance du porteur, côté but : assez loin pour ne pas faire mêlée.
const COVER_DIST := 6.0
## Une cible plus loin que ça fait sprinter.
const SPRINT_DIST := 6.0
## Les adversaires sont pris au marquage dès qu'ils passent ce x (fraction de half_length),
## avant la médiane, pour ne pas les laisser partir lancés dans notre dos.
const MARK_ZONE := 0.25
## Anticipation (s) sur la trajectoire d'un ballon en vol.
const CHASE_LEAD := 0.3
## Un marqueur plus loin que ça de sa place sprinte pour ne pas se faire distancer.
const MARK_SPRINT_DIST := 2.0
## Le presseur se place à cette distance du porteur, côté but : il tacle de face, pas de dos.
const PRESS_GAP := 1.0


## Un ordre par coéquipier ; null pour l'humain et pour le porteur.
static func orders(ctx: TacticsContext) -> Array:
	var out: Array = []
	out.resize(ctx.mates.size())
	var free: Array[int] = []
	for i in ctx.mates.size():
		if ctx.ai[i] and i != ctx.carrier_index:
			free.append(i)
	var hl := ctx.half_length
	var gap := DEF_GAP_ATTACK if ctx.phase == TacticsContext.Phase.ATTACK else DEF_GAP_DEFEND
	var line_x := clampf(ctx.ball.x - gap, -hl + 2.0, DEF_MAX_X)
	if ctx.phase == TacticsContext.Phase.ATTACK and ctx.carrier_index == -1:
		# Notre passe ou notre tir est en vol : un joueur va au-devant du ballon.
		var chaser := _closest(ctx, free, ctx.ball + ctx.ball_velocity * 0.5)
		if chaser != -1:
			out[chaser] = _order(ctx, chaser, ctx.ball + ctx.ball_velocity * CHASE_LEAD, true)
			free.erase(chaser)
	if ctx.phase != TacticsContext.Phase.ATTACK:
		var presser := _presser(ctx, free)
		if presser != -1:
			var press_at := ctx.ball
			if ctx.phase == TacticsContext.Phase.DEFEND:
				press_at = AIDecision.cover_position(ctx.carrier, Vector3(-hl, 0.0, 0.0), PRESS_GAP)
			out[presser] = _order(ctx, presser, press_at, true)
			(out[presser] as Order).tackle = ctx.phase == TacticsContext.Phase.DEFEND
			free.erase(presser)
		if ctx.phase == TacticsContext.Phase.DEFEND:
			var cover := _closest(ctx, free, ctx.ball)
			if cover != -1:
				var own_goal := Vector3(-hl, 0.0, 0.0)
				out[cover] = _order(ctx, cover, AIDecision.cover_position(ctx.carrier, own_goal, COVER_DIST), true)
				free.erase(cover)
	match ctx.phase:
		TacticsContext.Phase.DEFEND:
			_defend(ctx, free, out, line_x)
		TacticsContext.Phase.ATTACK:
			_attack(ctx, free, out, line_x)
		_:
			_loose(ctx, free, out)
	return out


static func _defend(ctx: TacticsContext, free: Array[int], out: Array, line_x: float) -> void:
	var hl := ctx.half_length
	var hw := ctx.half_width
	var own_goal := Vector3(-hl, 0.0, 0.0)
	# Marquage : les défenseurs restants se partagent les adversaires (le porteur est déjà pressé).
	var defs: Array[int] = []
	var def_pos: Array[Vector3] = []
	var def_sides: Array[int] = []
	for i in free:
		if ctx.lines[i] == Formation.Line.DEF:
			defs.append(i)
			def_pos.append(ctx.mates[i])
			def_sides.append(ctx.sides[i])
	var targets: Array[Vector3] = []
	for o in ctx.opponents:
		if o.distance_to(ctx.carrier) > 0.5:
			targets.append(o)
	var mark_x := MARK_ZONE * hl
	var marks := Marking.assign(def_pos, def_sides, targets, mark_x)
	for k in defs.size():
		var i := defs[k]
		if marks[k] != -1:
			out[i] = _mark_order(ctx, i, Marking.goal_side(targets[marks[k]], own_goal, MARK_GAP))
		else:
			out[i] = _order(ctx, i, Vector3(line_x, 0.0, ctx.bases[i].z), false)
	# Les milieux suivent les adversaires de notre moitié que les défenseurs n'ont pas pris.
	var marked: Array[int] = []
	for m in marks:
		if m != -1:
			marked.append(m)
	var runners: Array[Vector3] = []
	for t in targets.size():
		if not marked.has(t):
			runners.append(targets[t])
	var mids: Array[int] = []
	var mid_pos: Array[Vector3] = []
	var any_side: Array[int] = []
	for i in free:
		if ctx.lines[i] == Formation.Line.MID:
			mids.append(i)
			mid_pos.append(ctx.mates[i])
			any_side.append(0)
	# Les milieux ne suivent un adversaire que dans notre tiers : sinon ils tiennent leur zone.
	var mid_marks := Marking.assign(mid_pos, any_side, runners, -hl / 3.0)
	for k in mids.size():
		if mid_marks[k] != -1:
			var i := mids[k]
			out[i] = _mark_order(ctx, i, Marking.goal_side(runners[mid_marks[k]], own_goal, MARK_GAP))
	for i in free:
		if out[i] != null:
			continue
		match ctx.lines[i]:
			Formation.Line.MID:
				# Entre le ballon et notre but, de son côté, pour couper l'axe.
				var x := maxf(ctx.ball.x - 3.0, line_x + 2.0)
				var z := clampf(ctx.ball.z * 0.5 + ctx.sides[i] * 0.3 * hw, -hw + 1.0, hw - 1.0)
				out[i] = _order(ctx, i, Vector3(x, 0.0, z), false)
			Formation.Line.FWD:
				# Pas de contre-pressing : l'attaquant reste devant pour la contre-attaque.
				var x := clampf(ctx.ball.x + 8.0, -0.1 * hl, 0.3 * hl)
				out[i] = _order(ctx, i, Vector3(x, 0.0, ctx.bases[i].z), false)


static func _attack(ctx: TacticsContext, free: Array[int], out: Array, line_x: float) -> void:
	var hl := ctx.half_length
	var hw := ctx.half_width
	var taken: Array[Vector3] = []
	for i in free:
		match ctx.lines[i]:
			Formation.Line.DEF:
				var z := clampf(ctx.bases[i].z * 1.2, -hw + 1.5, hw - 1.5)
				out[i] = _order(ctx, i, Vector3(line_x, 0.0, z), false)
			Formation.Line.MID:
				var spot := SupportSpots.support(ctx.carrier, ctx.mates[i], ctx.sides[i], ctx.opponents,
						taken, hl, hw, _prev(ctx, i))
				taken.append(spot)
				out[i] = _order(ctx, i, spot, false)
			Formation.Line.FWD:
				var spot := SupportSpots.space(ctx.carrier, ctx.mates[i], ctx.opponents, taken, hl, hw, _prev(ctx, i))
				taken.append(spot)
				out[i] = _order(ctx, i, spot, false)


static func _loose(ctx: TacticsContext, free: Array[int], out: Array) -> void:
	var hl := ctx.half_length
	var hw := ctx.half_width
	for i in free:
		var p := ctx.bases[i]
		p.x = clampf(p.x + ctx.ball.x * 0.4, -hl + 1.0, hl - 1.0)
		p.z = clampf(p.z + ctx.ball.z * 0.3, -hw + 1.0, hw - 1.0)
		out[i] = _order(ctx, i, p, false)


## DEFEND : le plus proche du ballon dont la zone contient le ballon ; sinon le plus proche.
## LOOSE : le plus proche tout court, sauf un défenseur si le ballon est au-delà de sa limite.
static func _presser(ctx: TacticsContext, free: Array[int]) -> int:
	if ctx.phase == TacticsContext.Phase.LOOSE:
		var can_reach: Array[int] = []
		for i in free:
			if ctx.lines[i] != Formation.Line.DEF or ctx.ball.x <= DEF_MAX_X:
				can_reach.append(i)
		var c := _closest(ctx, can_reach, ctx.ball)
		return c if c != -1 else _closest(ctx, free, ctx.ball)
	var in_zone: Array[int] = []
	for i in free:
		if _in_zone(ctx.lines[i], ctx.ball.x, ctx.half_length):
			in_zone.append(i)
	var best := _closest(ctx, in_zone, ctx.ball)
	return best if best != -1 else _closest(ctx, free, ctx.ball)


static func _in_zone(line: int, x: float, hl: float) -> bool:
	match line:
		Formation.Line.DEF:
			return x <= 0.0
		Formation.Line.MID:
			return x >= -0.7 * hl and x <= 0.5 * hl
		_:
			return x >= -0.2 * hl


static func _closest(ctx: TacticsContext, candidates: Array[int], point: Vector3) -> int:
	var best := -1
	var best_d := INF
	for i in candidates:
		var d := ctx.mates[i].distance_squared_to(point)
		if d < best_d:
			best_d = d
			best = i
	return best


static func _order(ctx: TacticsContext, i: int, target: Vector3, sprint: bool) -> Order:
	var t := Vector3(target.x, 0.0, target.z)
	if ctx.lines[i] == Formation.Line.DEF:
		t.x = minf(t.x, DEF_MAX_X)
	return Order.new(t, sprint or ctx.mates[i].distance_to(t) > SPRINT_DIST)


static func _mark_order(ctx: TacticsContext, i: int, target: Vector3) -> Order:
	var o := _order(ctx, i, target, false)
	o.sprint = o.sprint or ctx.mates[i].distance_to(o.target) > MARK_SPRINT_DIST
	return o


static func _prev(ctx: TacticsContext, i: int) -> Vector3:
	return ctx.prev_targets[i] if i < ctx.prev_targets.size() else Vector3.INF
