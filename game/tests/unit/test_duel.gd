extends TestCase


func test_tackle_threshold() -> void:
	var carrier := PlayerStats.new()
	assert_true(not Duel.tackle_succeeds(carrier, 0.49))
	assert_true(Duel.tackle_succeeds(carrier, 0.5))
	carrier.dribbling = 100
	assert_true(not Duel.tackle_succeeds(carrier, 0.69))


func test_no_tackle_from_behind() -> void:
	# Porteur en (0,0,0) qui court vers +X : un tacleur dans son dos ne peut pas tacler.
	var pos := Vector3.ZERO
	var facing := Vector3(1, 0, 0)
	assert_true(not Duel.can_tackle_from(pos, facing, Vector3(-1.2, 0, 0)))
	assert_true(not Duel.can_tackle_from(pos, facing, Vector3(-1.0, 0, 0.6)))


func test_tackle_from_front_or_side() -> void:
	var pos := Vector3.ZERO
	var facing := Vector3(1, 0, 0)
	assert_true(Duel.can_tackle_from(pos, facing, Vector3(1.2, 0, 0)))
	assert_true(Duel.can_tackle_from(pos, facing, Vector3(0, 0, 1.2)))
	assert_true(Duel.can_tackle_from(pos, facing, Vector3(0, 0, -1.2)))
	# Le côté arrière proche reste autorisé (épaule contre épaule).
	assert_true(Duel.can_tackle_from(pos, facing, Vector3(-0.3, 0, 1.2)))


func test_tackle_direction_ignores_height() -> void:
	assert_true(not Duel.can_tackle_from(Vector3.ZERO, Vector3(1, 0.5, 0), Vector3(-1.2, 1.0, 0)))
