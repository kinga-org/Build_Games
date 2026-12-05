class_name Marking
extends RefCounted
## Marquage des défenseurs, en repère local (l'équipe attaque +X, son but est en x = -half_length).

## Un adversaire à moins de CENTRAL_BAND m de l'axe peut être pris par les deux défenseurs.
const CENTRAL_BAND := 2.0


## Pour chaque défenseur, l'index de l'adversaire à marquer, ou -1. Le côté est une préférence.
## Seuls les adversaires avec x < max_x comptent (par défaut : notre moitié). Du plus avancé (x le plus petit)
## au moins avancé, chacun va au défenseur libre de son côté le plus proche. Jamais deux fois
## le même adversaire.
static func assign(defenders: Array[Vector3], sides: Array[int], opponents: Array[Vector3],
		max_x: float = 0.0) -> Array[int]:
	var result: Array[int] = []
	result.resize(defenders.size())
	result.fill(-1)
	var order: Array[int] = []
	for i in opponents.size():
		if opponents[i].x < max_x:
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return opponents[a].x < opponents[b].x)
	# 1er passage : chacun de son côté. 2e passage : un défenseur resté libre glisse sur
	# l'adversaire non marqué le plus avancé, quel que soit le côté.
	var taken: Array[int] = []
	for strict in [true, false]:
		for oi in order:
			if taken.has(oi):
				continue
			var opp := opponents[oi]
			var best := -1
			var best_d := INF
			for di in defenders.size():
				if result[di] != -1 or (strict and not _on_side(opp, sides[di])):
					continue
				var d := defenders[di].distance_squared_to(opp)
				if d < best_d:
					best_d = d
					best = di
			if best != -1:
				result[best] = oi
				taken.append(oi)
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
