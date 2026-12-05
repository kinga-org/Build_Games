extends TestCase


func test_tackle_threshold() -> void:
	var carrier := PlayerStats.new()
	assert_true(not Duel.tackle_succeeds(carrier, 0.49))
	assert_true(Duel.tackle_succeeds(carrier, 0.5))
	carrier.dribbling = 100
	assert_true(not Duel.tackle_succeeds(carrier, 0.69))
