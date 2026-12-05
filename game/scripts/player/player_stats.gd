class_name PlayerStats
extends Resource
## Stats d'un joueur (0-100) et leur traduction en valeurs physiques.

@export_range(0, 100) var speed: int = 50
@export_range(0, 100) var shooting: int = 50
@export_range(0, 100) var passing: int = 50
@export_range(0, 100) var dribbling: int = 50
@export_range(0, 100) var stamina: int = 50


func run_speed() -> float:
	return lerpf(5.0, 7.0, speed / 100.0)


func sprint_speed() -> float:
	return run_speed() * 1.35


func shot_speed(charge: float) -> float:
	return lerpf(8.0, lerpf(18.0, 28.0, shooting / 100.0), charge)


func pass_error_deg() -> float:
	return lerpf(8.0, 1.0, passing / 100.0)


func dribble_keep_chance() -> float:
	return lerpf(0.3, 0.7, dribbling / 100.0)


func stamina_max() -> float:
	return lerpf(60.0, 120.0, stamina / 100.0)
