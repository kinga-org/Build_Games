extends TestCase

const A := AIDecision.Action


func _arr(points: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.assign(points)
	return out


func test_shoot_when_close() -> void:
	assert_eq(AIDecision.carrier_action(10.0, 5.0, true, false, 0.9), A.SHOOT)
	assert_eq(AIDecision.carrier_action(12.0, 5.0, true, false, 0.9), A.SHOOT)


func test_pass_to_human_first() -> void:
	assert_eq(AIDecision.carrier_action(20.0, 2.0, true, true, 0.5), A.PASS_TO_HUMAN)


func test_pass_under_pressure() -> void:
	assert_eq(AIDecision.carrier_action(20.0, 2.0, true, false, 0.9), A.PASS)


func test_dribble_otherwise() -> void:
	assert_eq(AIDecision.carrier_action(20.0, 2.0, false, false, 0.9), A.DRIBBLE)
	assert_eq(AIDecision.carrier_action(20.0, 5.0, true, true, 0.7), A.DRIBBLE)


func test_closest_index() -> void:
	assert_eq(AIDecision.closest_index(_arr([Vector3(5, 0, 0), Vector3(1, 0, 0), Vector3(3, 0, 0)]), Vector3.ZERO), 1)
	assert_eq(AIDecision.closest_index(_arr([]), Vector3.ZERO), -1)


func test_cover_position_between_carrier_and_own_goal() -> void:
	assert_vec_near(AIDecision.cover_position(Vector3(0, 0, 0), Vector3(20, 0, 0), 3.0), Vector3(3, 0, 0))


func test_cover_position_never_behind_goal() -> void:
	assert_vec_near(AIDecision.cover_position(Vector3(18, 0, 0), Vector3(20, 0, 0), 3.0), Vector3(19, 0, 0))


func test_second_closest_index() -> void:
	assert_eq(AIDecision.second_closest_index(_arr([Vector3(5, 0, 0), Vector3(1, 0, 0), Vector3(3, 0, 0)]), Vector3.ZERO), 2)
	assert_eq(AIDecision.second_closest_index(_arr([Vector3(1, 0, 0)]), Vector3.ZERO), -1)
