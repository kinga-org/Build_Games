class_name Duel
extends RefCounted
## Résolution d'un tacle : le porteur garde le ballon avec une chance liée à son dribble.


static func tackle_succeeds(carrier: PlayerStats, roll: float) -> bool:
	return roll >= carrier.dribble_keep_chance()
