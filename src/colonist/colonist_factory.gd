## Creates the colonists a new game starts with (FR-COL-17).
## GameClock.startNewGame() callers pass the result to setColonists().
class_name ColonistFactory
extends RefCounted


## The three starting colonists A, B and C (FR-COL-17). Skeleton for B3.
static func createStartingColonists() -> Array[Colonist]:
	return []
