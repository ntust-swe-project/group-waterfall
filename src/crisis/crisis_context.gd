## Everything a crisis needs to act on the world (HW5 Part B design review #9).
##
## Passing the RNG in makes a crisis reproducible from a seed, and passing the
## targets in lets [method Crisis.apply] report "no valid target" with false.
class_name CrisisContext
extends RefCounted

## Source of randomness; seed it to replay the same crisis.
var rng: RandomNumberGenerator
## Ids of the things this crisis may hit (HW5 EquipmentFailure without a station).
var targets: Array
## Colonists that can be affected (ColonistDeterioration, IF-07).
var colonists: Array
## The station facility crises damage through Station.damageFacilities()
## (SDS class-station-crisis). Null in the HW5 tests.
var station: Station


func _init(p_rng: RandomNumberGenerator, p_targets: Array, p_colonists: Array, p_station: Station = null) -> void:
	rng = p_rng
	targets = p_targets
	colonists = p_colonists
	station = p_station
