extends TestCase


func test_charge_grows_and_caps() -> void:
	var c := ShotCharge.new()
	c.begin()
	c.update(0.5)
	assert_near(c.value(), 0.5)
	c.update(1.0)
	assert_near(c.value(), 1.0)


func test_release_returns_value() -> void:
	var c := ShotCharge.new()
	c.begin()
	c.update(0.3)
	assert_near(c.release(), 0.3)
	assert_true(not c.is_charging())


func test_release_without_begin() -> void:
	assert_near(ShotCharge.new().release(), -1.0)


func test_cancel_resets() -> void:
	var c := ShotCharge.new()
	c.begin()
	c.update(0.6)
	c.cancel()
	assert_true(not c.is_charging())
	assert_near(c.value(), 0.0)
	assert_near(c.release(), -1.0)
