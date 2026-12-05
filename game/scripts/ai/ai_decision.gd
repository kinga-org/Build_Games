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
