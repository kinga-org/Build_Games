class_name Marking
extends RefCounted
## Marquage des défenseurs, en repère local (l'équipe attaque +X, son but est en x = -half_length).

## Un adversaire à moins de CENTRAL_BAND m de l'axe peut être pris par les deux défenseurs.
const CENTRAL_BAND := 2.0


## Pour chaque défenseur, l'index de l'adversaire à marquer, ou -1.
## Seuls les adversaires dans notre moitié (x < 0) comptent. Du plus avancé (x le plus petit)
## au moins avancé, chacun va au défenseur libre de son côté le plus proche. Jamais deux fois
## le même adversaire.
static func assign(defenders: Array[Vector3], sides: Array[int], opponents: Array[Vector3]) -> Array[int]:
	var result: Array[int] = []
	result.resize(defenders.size())
	result.fill(-1)
	var order: Array[int] = []
	for i in opponents.size():
		if opponents[i].x < 0.0:
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return opponents[a].x < opponents[b].x)
	for oi in order:
		var opp := opponents[oi]
		var best := -1
		var best_d := INF
		for di in defenders.size():
			if result[di] != -1 or not _on_side(opp, sides[di]):
				continue
			var d := defenders[di].distance_squared_to(opp)
			if d < best_d:
				best_d = d
				best = di
		if best != -1:
			result[best] = oi
	return result


## Point à `gap` m de l'adversaire, vers notre but (Y = 0).
static func goal_side(opponent: Vector3, own_goal: Vector3, gap: float) -> Vector3:
	var to_goal := own_goal - opponent
	to_goal.y = 0.0
	var p := opponent + to_goal.normalized() * minf(gap, to_goal.length())
	p.y = 0.0
	return p


static func _on_side(opp: Vector3, side: int) -> bool:
	return side == 0 or absf(opp.z) < CENTRAL_BAND or signf(opp.z) == float(side)
