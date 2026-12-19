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
## return 1.0, so do not use it directly. Skeleton only: not implemented yet.
func nextFloat() -> float:
	return 0.0


## An int in [0, [param size]). Skeleton only: not implemented yet.
func nextIndex(_size: int) -> int:
	return 0
