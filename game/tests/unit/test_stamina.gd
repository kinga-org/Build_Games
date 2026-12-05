extends TestCase


func test_sprint_drains() -> void:
	var st := Stamina.new(90.0)
	assert_true(st.update(1.0, true))
	assert_near(st.current, 70.0)


func test_exhaustion_locks_sprint() -> void:
	var st := Stamina.new(90.0)
	for i in 5:
		st.update(1.0, true)
	assert_near(st.current, 0.0)
	assert_true(not st.update(1.0, true), "bloqué à 0")
	assert_near(st.current, 12.0, 0.001, "récupère quand le sprint est refusé")
	assert_true(not st.update(0.5, true), "toujours bloqué sous 25 %")
	st.update(1.0, false)
	assert_true(st.current >= 22.5)
	assert_true(st.update(0.1, true), "débloqué à 25 %")


func test_recover_capped() -> void:
	var st := Stamina.new(90.0)
	st.update(1.0, true)
	st.update(10.0, false)
	assert_near(st.current, 90.0)


func test_ratio() -> void:
	var st := Stamina.new(90.0)
	st.current = 45.0
	assert_near(st.ratio(), 0.5)


func test_spend_consumes_when_enough() -> void:
	var st := Stamina.new(90.0)
	assert_true(st.spend(15.0))
	assert_near(st.current, 75.0)


func test_spend_refused_when_insufficient() -> void:
	var st := Stamina.new(90.0)
	st.current = 10.0
	assert_true(not st.spend(15.0))
	assert_near(st.current, 10.0)
