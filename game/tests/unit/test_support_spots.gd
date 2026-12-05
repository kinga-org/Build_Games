extends TestCase

const HL := 20.0
const HW := 10.0


func _v(points: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.assign(points)
	return out


func test_support_spot_has_open_lane() -> void:
	var opp := _v([Vector3(4, 0, 0), Vector3(3, 0, -4), Vector3(3, 0, 4)])
	var s := SupportSpots.support(Vector3.ZERO, Vector3(-3, 0, -3), -1, opp, _v([]), HL, HW)
	assert_true(PassTargeting.lane_open(Vector3.ZERO, s, opp))


func test_support_prefers_own_side_and_forward_when_free() -> void:
	var s := SupportSpots.support(Vector3.ZERO, Vector3(0, 0, -5), -1, _v([]), _v([]), HL, HW)
	assert_true(s.z < 0.0)
	assert_true(s.x > 0.0)


func test_support_avoids_taken_spot() -> void:
	var first := SupportSpots.support(Vector3.ZERO, Vector3(0, 0, -5), -1, _v([]), _v([]), HL, HW)
	var second := SupportSpots.support(Vector3.ZERO, Vector3(0, 0, -5), -1, _v([]), _v([first]), HL, HW)
	assert_true(second.distance_to(first) >= SupportSpots.TAKEN_RADIUS)


func test_support_spot_inside_field_from_corner() -> void:
	var s := SupportSpots.support(Vector3(19, 0, 9.5), Vector3(15, 0, 5), 1, _v([]), _v([]), HL, HW)
	assert_true(absf(s.x) <= HL - SupportSpots.EDGE_MARGIN + 0.001)
	assert_true(absf(s.z) <= HW - SupportSpots.EDGE_MARGIN + 0.001)


func test_space_in_final_third_away_from_defenders() -> void:
	var opp := _v([Vector3(12, 0, -3), Vector3(12, 0, 0), Vector3(15, 0, -6)])
	var s := SupportSpots.space(Vector3(-2, 0, 0), Vector3(6, 0, 0), opp, HL, HW)
	assert_true(s.x >= 0.45 * HL - 0.001)
	assert_true(s.z > 0.0)
