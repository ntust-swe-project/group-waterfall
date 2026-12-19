## The random source of the crisis system (NFR-08, FR-CRI-02, FR-CRI-05).
##
## CrisisManager draws every trigger time and every crisis pick from here, so
## the same seed gives the same crises. Tests replace it with a subclass that
## returns chosen values: Godot does not let a script override the methods of
## the native RandomNumberGenerator, so this wrapper is the injection point.
class_name CrisisRandom
extends RefCounted

## Seeded engine RNG. Crises pick their targets with it (CrisisContext.rng).
var rng: RandomNumberGenerator


func _init(p_seed: int = 0) -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = p_seed


## A float in [0, 1): 0 included, 1 never returned. Godot's randf() can
## return 1.0, so do not use it directly.
func nextFloat() -> float:
	# randi() is in [0, 2^32 - 1], so the result is at most 1 - 2^-32.
	return rng.randi() / 4294967296.0


## An int in [0, [param size]); 0 when [param size] is 0 or less.
func nextIndex(size: int) -> int:
	if size <= 0:
		return 0
	return rng.randi_range(0, size - 1)
