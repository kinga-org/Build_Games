class_name ShotCharge
extends RefCounted
## Charge d'un tir : de 0 à 1 en FULL_TIME secondes.

const FULL_TIME := 1.0

var _charging := false
var _value := 0.0


func begin() -> void:
	_charging = true
	_value = 0.0


func update(delta: float) -> void:
	if _charging:
		_value = minf(_value + delta / FULL_TIME, 1.0)


## Termine la charge et renvoie sa valeur (0-1), ou -1.0 si aucune charge en cours.
func release() -> float:
	if not _charging:
		return -1.0
	_charging = false
	var v := _value
	_value = 0.0
	return v


func cancel() -> void:
	_charging = false
	_value = 0.0


func is_charging() -> bool:
	return _charging


func value() -> float:
	return _value
