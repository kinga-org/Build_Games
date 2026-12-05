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


func test_pass_when_opponent_closes_in() -> void:
	assert_eq(AIDecision.carrier_action(20.0, 4.0, true, false, 0.9), A.PASS)


func test_through_pass_without_pressure() -> void:
	assert_eq(AIDecision.carrier_action(20.0, 8.0, true, false, 0.9, 7.0), A.PASS)
	assert_eq(AIDecision.carrier_action(20.0, 8.0, true, false, 0.9, 2.0), A.DRIBBLE)


func test_dribble_when_no_open_pass() -> void:
	assert_eq(AIDecision.carrier_action(20.0, 1.0, false, false, 0.9, 9.0), A.DRIBBLE)


func test_choose_pass_skips_marked_and_blocked() -> void:
	var mates := _arr([Vector3(8, 0, 0), Vector3(6, 0, 5), Vector3(5, 0, -5)])
	var opp := _arr([Vector3(4, 0, 0.3), Vector3(6.5, 0, 5.5)])
	assert_eq(AIDecision.choose_pass(Vector3.ZERO, Vector3(1, 0, 0), mates, opp), 2)


func test_choose_pass_allows_back_pass() -> void:
	assert_eq(AIDecision.choose_pass(Vector3.ZERO, Vector3(1, 0, 0), _arr([Vector3(-5, 0, -3)]),
			_arr([Vector3(1.5, 0, 0)])), 0)


func test_choose_pass_prefers_human_run() -> void:
	var mates := _arr([Vector3(8, 0, -4), Vector3(6, 0, 4)])
	assert_eq(AIDecision.choose_pass(Vector3.ZERO, Vector3(1, 0, 0), mates, _arr([])), 0)
	assert_eq(AIDecision.choose_pass(Vector3.ZERO, Vector3(1, 0, 0), mates, _arr([]), 1), 1)


func test_choose_pass_none_when_too_close() -> void:
	assert_eq(AIDecision.choose_pass(Vector3.ZERO, Vector3(1, 0, 0), _arr([Vector3(1, 0, 0)]), _arr([])), -1)


func test_no_shot_when_blocked() -> void:
	# Un adversaire colle le porteur sur la ligne du but : pas de tir dans son corps.
	assert_eq(AIDecision.carrier_action(10.0, 0.7, false, false, 0.9, 0.0, false), A.DRIBBLE)
	assert_eq(AIDecision.carrier_action(10.0, 0.7, true, false, 0.9, 0.0, false), A.PASS)
	assert_eq(AIDecision.carrier_action(10.0, 0.7, true, false, 0.9, 0.0, true), A.SHOOT)


func test_dribble_goes_around_opponent_in_front() -> void:
	var d := AIDecision.dribble_dir(Vector3(1, 0, 0), Vector3.ZERO, Vector3(0.7, 0, 0.1))
	assert_near(d.length(), 1.0)
	assert_true(absf(d.z) > 0.7)
	assert_true(d.z < 0.0)  # l'adversaire penche à droite (z > 0) : on passe à gauche


func test_dribble_straight_when_opponent_behind() -> void:
	assert_vec_near(AIDecision.dribble_dir(Vector3(1, 0, 0), Vector3.ZERO, Vector3(-1, 0, 0)), Vector3(1, 0, 0))


func test_pass_lane_checked_to_lead_point() -> void:
	# Ligne libre vers où est le receveur, mais coupée vers où le ballon ira (receveur lancé).
	var from := Vector3.ZERO
	var mates: Array[Vector3] = [Vector3(8, 0, 0)]
	var leads: Array[Vector3] = [Vector3(8, 0, 6)]
	var opp: Array[Vector3] = [Vector3(4, 0, 3)]
	assert_eq(AIDecision.choose_pass(from, Vector3(1, 0, 0), mates, opp), 0)
	assert_eq(AIDecision.choose_pass(from, Vector3(1, 0, 0), mates, opp, -1, leads), -1)


func test_human_open_even_if_not_best_receiver() -> void:
	# L'humain, libre et ligne dégagée, reste « démarqué » même si un autre coéquipier a un meilleur score.
	var from := Vector3.ZERO
	var human := Vector3(-5, 0, 0)
	var mates: Array[Vector3] = [human, Vector3(12, 0, 0)]
	var opp: Array[Vector3] = [Vector3(-5, 0, 8)]
	assert_eq(AIDecision.choose_pass(from, Vector3(1, 0, 0), mates, opp), 1)
	assert_true(AIDecision.receiver_open(from, human, human, opp))
	assert_true(not AIDecision.receiver_open(from, human, human, [Vector3(-2.5, 0, 0)] as Array[Vector3]))
	assert_true(not AIDecision.receiver_open(from, human, human, [Vector3(-5, 0, 1)] as Array[Vector3]))
