## Everything a crisis needs to act on the world (HW5 Part B design review #9).
##
## Passing the RNG in makes a crisis reproducible from a seed, and passing the
## targets in lets [method Crisis.apply] report "no valid target" with false.
class_name CrisisContext
extends RefCounted

## Source of randomness; seed it to replay the same crisis.
var rng: RandomNumberGenerator
## Ids of the things this crisis may hit (for example equipment).
var targets: Array
## Colonists that can be affected.
var colonists: Array


func _init(p_rng: RandomNumberGenerator, p_targets: Array, p_colonists: Array) -> void:
	rng = p_rng
	targets = p_targets
	colonists = p_colonists
