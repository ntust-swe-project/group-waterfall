# Human-written tests (施家瑋) for communication: TC-STN-16.
extends GdUnitTestSuite


# TC-STN-16 / FR-STN-20
func test_comm_down_state() -> void:
	var station := Station.new(0)
	var spec := FacilitySpec.new(FacilityCatalog.COMM, FacilityCategory.FUNCTION, 4, 0)
	var list: Array[Facility] = []
	for i in 2:
		var facility := station.placeBuilt(spec, Vector2i(i, 0))
		assert_object(facility).is_not_null()
		list.append(facility)
	assert_int(station.getCommFacilities().size()).is_equal(2)
	assert_bool(station.isCommDown()).is_false()
	
	# 步驟 1：第一座損壞 100 → isCommDown() 是 false（還有一座在運作）
	var comm1 := list[0]
	comm1.damage = 100
	assert_bool(station.isCommDown()).is_false()

	# 步驟 2：第二座也損壞 100 → isCommDown() 是 true（通訊停止）
	var comm2 := list[1]
	comm2.damage = 100
	assert_bool(station.isCommDown()).is_true()

	# 步驟 3：修好其中 1 座 → isCommDown() 是 false（恢復通訊）
	station.completeRepair(comm1)
	assert_bool(station.isCommDown()).is_false()