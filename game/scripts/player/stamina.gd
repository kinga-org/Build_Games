class_name Stamina
extends RefCounted
## Jauge d'endurance : le sprint la vide, le reste du temps elle remonte.
## À zéro, le sprint est bloqué jusqu'à ce que la jauge revienne à UNLOCK_RATIO.

const DRAIN_PER_SEC := 20.0
const RECOVER_PER_SEC := 12.0
const UNLOCK_RATIO := 0.25

var current: float
var max_value: float
var _locked := false


func _init(p_max_value: float) -> void:
	max_value = p_max_value
	current = p_max_value


## Renvoie true si le sprint est autorisé pendant cette frame.
func update(delta: float, wants_sprint: bool) -> bool:
	if _locked and current >= max_value * UNLOCK_RATIO:
		_locked = false
	var allowed := wants_sprint and not _locked and current > 0.0
	if allowed:
		current = maxf(current - DRAIN_PER_SEC * delta, 0.0)
		if current <= 0.0:
			_locked = true
	else:
		current = minf(current + RECOVER_PER_SEC * delta, max_value)
	return allowed


## Dépense ponctuelle (ex. dribble). Renvoie false si la jauge est insuffisante.
func spend(amount: float) -> bool:
	if _locked or current < amount:
		return false
	current -= amount
	return true


func ratio() -> float:
	return current / max_value
