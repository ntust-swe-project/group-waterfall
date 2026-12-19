# Human-written tests (施家瑋) for station integrity: TC-STN-10.
extends GdUnitTestSuite


# TC-STN-10 / FR-STN-12, FR-STN-13
func test_integrity_range_and_formula() -> void:
	var station := Station.new(0)
	var spec := FacilitySpec.new("test_Factory", FacilityCategory.AUTO_PRODUCTION, 4, 1)
	var list: Array[Facility] = []
	var integrity := 0.0
	for i in 5:
		var facility := station.placeBuilt(spec, Vector2i(i, 0))
		assert_object(facility).is_not_null()
		list.append(facility)
	
	# 步驟 1：全部損壞 0 → 完整度 100
	for f in list:
		f.damage = 0
	integrity = station.computeIntegrity()
	assert_float(integrity).is_equal_approx(100.0, 0.001)
	
	# 步驟 2：一座損壞 30 → 94；同一座改成 60 → 88
	var facility0 := list[0]
	facility0.damage = 30
	integrity = station.computeIntegrity()
	assert_float(integrity).is_equal_approx(94.0, 0.001)

	facility0.damage = 60
	integrity = station.computeIntegrity()
	assert_float(integrity).is_equal_approx(88.0, 0.001)

	# 步驟 3：再放三座沒有損壞的設施 → 仍是 88 （多蓋設施不會讓完整度上升）
	for i in 3:
		var facility := station.placeBuilt(spec, Vector2i(5 + i, 0))
		assert_object(facility).is_not_null()
		facility.damage = 0
		list.append(facility)
	integrity = station.computeIntegrity()
	assert_float(integrity).is_equal_approx(88.0, 0.001)

	# 步驟 4：八座全部損壞 100 → 0 （原本算出來是 −60，被 max 擋在 0）
	for f in list:
		f.damage = 100
	integrity = station.computeIntegrity()
	assert_float(integrity).is_equal_approx(0.0, 0.001)