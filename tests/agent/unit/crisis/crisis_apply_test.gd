# HW5 Part B design review #9: Crisis.apply(ctx: CrisisContext) -> bool.
# The context carries the RNG, so the same seed gives the same result, and
# apply() returns false when there is no valid target.
extends GdUnitTestSuite

const SEED := 12345


func test_equipment_failure_without_target_reports_false() -> void:
	# Arrange: no target to damage
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var ctx := CrisisContext.new(rng, [], [])
	var crisis := EquipmentFailure.new()

	# Act
	var applied := crisis.apply(ctx)

	# Assert: the crisis reports "nothing happened" and damages nothing
	assert_bool(applied).is_false()
	assert_array(crisis.damaged_ids).is_empty()


func test_equipment_failure_is_deterministic_for_same_seed() -> void:
	# Arrange: two runs with the same seed and the same targets
	var targets := ["generator", "greenhouse", "workshop", "radio", "pump"]
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = SEED
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = SEED
	var crisis_a := EquipmentFailure.new()
	var crisis_b := EquipmentFailure.new()

	# Act
	var applied_a := crisis_a.apply(CrisisContext.new(rng_a, targets, []))
	var applied_b := crisis_b.apply(CrisisContext.new(rng_b, targets, []))

	# Assert: both succeed and pick the same target
	assert_bool(applied_a).is_true()
	assert_bool(applied_b).is_true()
	assert_array(crisis_a.damaged_ids).has_size(1)
	assert_array(crisis_a.damaged_ids).is_equal(crisis_b.damaged_ids)
