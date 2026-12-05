extends TestCase


func _arr(points: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.assign(points)
	return out


func test_picks_best_in_cone() -> void:
	var c := _arr([Vector3(10, 0, 1), Vector3(5, 0, 5), Vector3(-5, 0, 0)])
	assert_eq(PassTargeting.pick_target(Vector3.ZERO, Vector3(1, 0, 0), c), 0)


func test_no_candidate_in_cone_returns_minus_one() -> void:
	assert_eq(PassTargeting.pick_target(Vector3.ZERO, Vector3(1, 0, 0), _arr([Vector3(0, 0, 10)])), -1)


func test_beyond_max_dist() -> void:
	assert_eq(PassTargeting.pick_target(Vector3.ZERO, Vector3(1, 0, 0), _arr([Vector3(35, 0, 0)])), -1)


func test_prefers_closer_at_same_angle() -> void:
	var c := _arr([Vector3(20, 0, 0), Vector3(8, 0, 0)])
	assert_eq(PassTargeting.pick_target(Vector3.ZERO, Vector3(1, 0, 0), c), 1)


func test_ignores_vertical_aim() -> void:
	assert_eq(PassTargeting.pick_target(Vector3.ZERO, Vector3(1, 0.5, 0), _arr([Vector3(10, 0, 0)])), 0)


func test_empty_candidates() -> void:
	assert_eq(PassTargeting.pick_target(Vector3.ZERO, Vector3(1, 0, 0), _arr([])), -1)


func test_pass_speed() -> void:
	assert_near(PassTargeting.pass_speed(0.0), 8.0)
	assert_near(PassTargeting.pass_speed(5.0), 11.0)
	assert_near(PassTargeting.pass_speed(30.0), 20.0)


func test_lead_position() -> void:
	assert_vec_near(PassTargeting.lead_position(Vector3.ZERO, Vector3(10, 0, 0), Vector3(0, 0, 2), 10.0),
			Vector3(10, 0, 2))


func test_lane_blocked_by_opponent_on_segment() -> void:
	assert_true(not PassTargeting.lane_open(Vector3.ZERO, Vector3(10, 0, 0), _arr([Vector3(5, 0, 0.5)])))


func test_lane_open_when_opponent_far_from_segment() -> void:
	assert_true(PassTargeting.lane_open(Vector3.ZERO, Vector3(10, 0, 0), _arr([Vector3(5, 0, 3)])))


func test_lane_ignores_opponent_beyond_receiver() -> void:
	assert_true(PassTargeting.lane_open(Vector3.ZERO, Vector3(10, 0, 0), _arr([Vector3(13, 0, 0)])))
