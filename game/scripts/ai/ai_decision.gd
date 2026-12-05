class_name AIDecision
extends RefCounted
## Décisions pures de l'IA.

enum Action { SHOOT, PASS_TO_HUMAN, PASS, DRIBBLE }

const SHOOT_DIST := 12.0
const PRESSURE_DIST := 2.5
const HUMAN_PASS_CHANCE := 0.6


static func carrier_action(dist_to_goal: float, pressure_dist: float, open_teammate: bool,
		human_open: bool, roll: float) -> Action:
	if dist_to_goal <= SHOOT_DIST:
		return Action.SHOOT
	if human_open and roll < HUMAN_PASS_CHANCE:
		return Action.PASS_TO_HUMAN
	if pressure_dist < PRESSURE_DIST and open_teammate:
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
