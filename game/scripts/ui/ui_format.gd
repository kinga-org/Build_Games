class_name UIFormat
extends RefCounted
## Formats d'affichage.


## Secondes → "m:ss", arrondi à la seconde supérieure (un chrono à 0,4 s affiche encore 0:01).
static func clock(seconds: float) -> String:
	var s := maxi(ceili(seconds), 0)
	return "%d:%02d" % [s / 60, s % 60]
