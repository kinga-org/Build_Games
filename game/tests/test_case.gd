class_name TestCase
extends RefCounted
## Base des tests unitaires : chaque assertion ratée ajoute un message à `failures`.

var failures: Array[String] = []


func _fail(text: String, msg: String) -> void:
	failures.append(text if msg.is_empty() else "%s (%s)" % [text, msg])


func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		_fail("attendu %s, obtenu %s" % [str(expected), str(actual)], msg)


func assert_true(cond: bool, msg: String = "") -> void:
	if not cond:
		_fail("condition fausse", msg)


func assert_near(actual: float, expected: float, eps: float = 0.001, msg: String = "") -> void:
	if absf(actual - expected) > eps:
		_fail("attendu %s ± %s, obtenu %s" % [expected, eps, actual], msg)


func assert_vec_near(actual: Vector3, expected: Vector3, eps: float = 0.001, msg: String = "") -> void:
	if actual.distance_to(expected) > eps:
		_fail("attendu %s ± %s, obtenu %s" % [expected, eps, actual], msg)
