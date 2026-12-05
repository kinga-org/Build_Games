class_name AIDecision
extends RefCounted
## Décisions pures de l'IA.

enum Action { SHOOT, PASS_TO_HUMAN, PASS, DRIBBLE }

const SHOOT_DIST := 12.0
## Un adversaire plus près que ça : le porteur cherche une passe.
const PASS_PRESSURE := 5.0
## Sans pression, le porteur passe si un coéquipier libre est au moins THROUGH_GAIN m plus avancé.
const THROUGH_GAIN := 6.0
const PASS_MIN_DIST := 3.0
const PASS_MAX_DIST := 18.0
## Un receveur avec un adversaire plus près que ça est marqué : pas de passe.
const MARKED_DIST := 1.5
## Un adversaire plus près que ça, et devant (dans ±60°), fait dribbler de côté.
const AVOID_DIST := 3.0
const AVOID_COS := 0.5
## Dégagement minimal autour de la trajectoire d'un tir.
const SHOT_CLEARANCE := 0.8
## Bonus pour le receveur préféré (l'humain qui fait un appel).
const PREFER_BONUS := 3.0
const HUMAN_PASS_CHANCE := 0.6


static func carrier_action(dist_to_goal: float, pressure_dist: float, open_teammate: bool,
		human_open: bool, roll: float, forward_gain: float = 0.0, shot_open: bool = true) -> Action:
	# Pas de tir dans le corps d'un adversaire qui bouche la trajectoire.
	if dist_to_goal <= SHOOT_DIST and shot_open:
		return Action.SHOOT
	if human_open and roll < HUMAN_PASS_CHANCE:
		return Action.PASS_TO_HUMAN
	if open_teammate and (pressure_dist < PASS_PRESSURE or forward_gain > THROUGH_GAIN):
		return Action.PASS
	return Action.DRIBBLE


static func closest_index(positions: Array[Vector3], point: Vector3) -> int:
	var best := -1
	var best_d := INF
	for i in positions.size():
		var d := positions[i].distance_squared_to(point)
		if d < best_d:
			best_d = d
			best = i
	return best


static func second_closest_index(positions: Array[Vector3], point: Vector3) -> int:
	var first := closest_index(positions, point)
	var best := -1
	var best_d := INF
	for i in positions.size():
		if i == first:
			continue
		var d := positions[i].distance_squared_to(point)
		if d < best_d:
			best_d = d
			best = i
	return best


## Point de couverture : sur la ligne porteur → son propre but, à `dist` mètres du porteur,
## sans dépasser le point situé à 1 m devant le but.
static func cover_position(carrier_pos: Vector3, own_goal: Vector3, dist: float) -> Vector3:
	var to_goal := own_goal - carrier_pos
	to_goal.y = 0.0
	var d := minf(dist, maxf(to_goal.length() - 1.0, 0.0))
	return carrier_pos + to_goal.normalized() * d


## Meilleur receveur : à PASS_MIN_DIST–PASS_MAX_DIST m, ligne libre, pas marqué de près.
## Score = progression vers le but × 0,3 + liberté (adversaire le plus proche, plafonné à 6 m) × 0,5,
## + PREFER_BONUS pour `prefer`. Passes latérales et en retrait permises. -1 si aucun.
## `leads` : point où le ballon sera envoyé pour chaque receveur (devant un joueur lancé) ;
## s'il est donné, la ligne vers ce point doit aussi être libre.
static func choose_pass(from: Vector3, goal_dir: Vector3, mates: Array[Vector3], opponents: Array[Vector3],
		prefer: int = -1, leads: Array[Vector3] = []) -> int:
	var dir := Vector3(goal_dir.x, 0.0, goal_dir.z).normalized()
	var best := -1
	var best_score := -INF
	for i in mates.size():
		var to := mates[i] - from
		to.y = 0.0
		var d := to.length()
		if d < PASS_MIN_DIST or d > PASS_MAX_DIST:
			continue
		if not receiver_open(from, mates[i], leads[i] if i < leads.size() else mates[i], opponents):
			continue
		var free := _nearest_dist(mates[i], opponents)
		var score := to.dot(dir) * 0.3 + minf(free, 6.0) * 0.5
		if i == prefer:
			score += PREFER_BONUS
		if score > best_score:
			best_score = score
			best = i
	return best


## Vrai si on peut servir ce coéquipier : lignes libres vers lui et vers `lead` (où le ballon
## sera envoyé), et aucun adversaire à moins de MARKED_DIST de lui.
static func receiver_open(from: Vector3, mate: Vector3, lead: Vector3, opponents: Array[Vector3]) -> bool:
	return PassTargeting.lane_open(from, mate, opponents) and PassTargeting.lane_open(from, lead, opponents) \
			and _nearest_dist(mate, opponents) >= MARKED_DIST


static func _nearest_dist(p: Vector3, others: Array[Vector3]) -> float:
	var d := INF
	for o in others:
		d = minf(d, Vector2(o.x - p.x, o.z - p.z).length())
	return d


## Direction de dribble : vers le but, sauf si un adversaire proche est devant ; alors on le
## contourne par le côté opposé à son décalage (au lieu de foncer dans son corps).
static func dribble_dir(to_goal: Vector3, carrier: Vector3, opponent: Vector3) -> Vector3:
	var goal := Vector3(to_goal.x, 0.0, to_goal.z).normalized()
	var to_opp := Vector3(opponent.x - carrier.x, 0.0, opponent.z - carrier.z)
	if to_opp.length() > AVOID_DIST or to_opp.length() < 0.001 or goal.dot(to_opp.normalized()) < AVOID_COS:
		return goal
	var perp := Vector3(-goal.z, 0.0, goal.x)
	var side := -1.0 if to_opp.dot(perp) > 0.0 else 1.0
	return (perp * side * 0.85 + goal * 0.5).normalized()
