extends TestCase


func _v(points: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.assign(points)
	return out


func _i(values: Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(values)
	return out


func test_each_defender_takes_own_side() -> void:
	var r := Marking.assign(_v([Vector3(-12, 0, -4), Vector3(-12, 0, 4)]), _i([-1, 1]),
			_v([Vector3(-6, 0, 5), Vector3(-7, 0, -5)]))
	assert_eq(r, _i([1, 0]))


func test_never_same_opponent_twice() -> void:
	var r := Marking.assign(_v([Vector3(-12, 0, -4), Vector3(-12, 0, 4)]), _i([-1, 1]),
			_v([Vector3(-5, 0, -5), Vector3(-8, 0, -6), Vector3(-9, 0, -3)]))
	assert_true(r[0] != r[1] or r[0] == -1)
	assert_eq(r[0], 2)  # le plus avancé côté gauche
	assert_eq(r[1], 1)  # personne de son côté : il glisse sur le suivant le plus avancé


func test_central_opponent_goes_to_closest() -> void:
	var r := Marking.assign(_v([Vector3(-12, 0, -4), Vector3(-12, 0, 3)]), _i([-1, 1]), _v([Vector3(-8, 0, 1)]))
	assert_eq(r, _i([-1, 0]))


func test_opponents_in_their_half_ignored() -> void:
	assert_eq(Marking.assign(_v([Vector3(-12, 0, -4)]), _i([-1]), _v([Vector3(3, 0, -4)])), _i([-1]))


func test_goal_side_is_between_opponent_and_goal() -> void:
	assert_vec_near(Marking.goal_side(Vector3(-10, 0, 0), Vector3(-20, 0, 0), 1.5), Vector3(-11.5, 0, 0))


func test_mark_zone_can_extend_past_halfway() -> void:
	assert_eq(Marking.assign(_v([Vector3(-12, 0, -4)]), _i([-1]), _v([Vector3(3, 0, -4)]), 5.0), _i([0]))
