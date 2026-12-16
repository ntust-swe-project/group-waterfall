# HW5 Part B design review #1: a supply reservation is settled at most once,
# so settling it twice cannot take supply held by another reservation.
extends GdUnitTestSuite

const START_SUPPLY := 10
const BUILD_COST := 3
const EAT_COST := 1


func test_reservation_cannot_be_settled_twice() -> void:
	# Arrange: a BUILD and an EAT reservation share the stock
	var station := Station.new(START_SUPPLY)
	var build := station.reserveSupply(BUILD_COST)
	var _eat := station.reserveSupply(EAT_COST)

	# Act
	var first := station.consumeSupply(build)
	var second := station.consumeSupply(build)

	# Assert: the second settle is refused and the EAT reservation is untouched
	var supply := station.getSupply()
	assert_bool(first).is_true()
	assert_bool(second).is_false()
	assert_int(supply["total"]).is_equal(START_SUPPLY - BUILD_COST)
	assert_int(supply["reserved"]).is_equal(EAT_COST)


func test_released_reservation_cannot_be_consumed() -> void:
	# Arrange: a build is canceled, so its reservation is released
	var station := Station.new(START_SUPPLY)
	var build := station.reserveSupply(BUILD_COST)
	station.releaseSupply(build)

	# Act: a late "build completed" tries to spend it
	var consumed := station.consumeSupply(build)

	# Assert
	assert_bool(consumed).is_false()
	assert_int(station.getSupply()["total"]).is_equal(START_SUPPLY)
	assert_int(station.getSupply()["reserved"]).is_equal(0)


func test_reserve_more_than_available_returns_null() -> void:
	# Arrange
	var station := Station.new(START_SUPPLY)
	station.reserveSupply(START_SUPPLY - EAT_COST)

	# Act
	var too_much := station.reserveSupply(EAT_COST + 1)

	# Assert: 0 <= R <= F still holds
	assert_object(too_much).is_null()
	assert_int(station.getSupply()["available"]).is_equal(EAT_COST)


func test_consume_lowers_total_and_reserved() -> void:
	# Arrange
	var station := Station.new(START_SUPPLY)
	var eat := station.reserveSupply(EAT_COST)

	# Act
	station.consumeSupply(eat)

	# Assert
	var supply := station.getSupply()
	assert_int(supply["total"]).is_equal(START_SUPPLY - EAT_COST)
	assert_int(supply["reserved"]).is_equal(0)
	assert_bool(eat.is_settled()).is_true()
