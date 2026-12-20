## Creates the colonists a new game starts with (FR-COL-17).
## GameClock.startNewGame() callers pass the result to setColonists().
class_name ColonistFactory
extends RefCounted

# Starting colonist rule values. They move to the config file later (NFR-07).

## Id of starting colonist A (FR-COL-17).
const COLONIST_A_ID: String = "A"
## Build skill level of colonist A (FR-COL-17).
const COLONIST_A_BUILD_SKILL: int = 2
## Repair skill level of colonist A (FR-COL-17).
const COLONIST_A_REPAIR_SKILL: int = 1
## Production skill level of colonist A (FR-COL-17).
const COLONIST_A_PRODUCTION_SKILL: int = 0
## Environment tolerance of colonist A (FR-COL-17, FR-COL-18).
const COLONIST_A_TOLERANCE: int = 0

## Id of starting colonist B (FR-COL-17).
const COLONIST_B_ID: String = "B"
## Build skill level of colonist B (FR-COL-17).
const COLONIST_B_BUILD_SKILL: int = 0
## Repair skill level of colonist B (FR-COL-17).
const COLONIST_B_REPAIR_SKILL: int = 2
## Production skill level of colonist B (FR-COL-17).
const COLONIST_B_PRODUCTION_SKILL: int = 1
## Environment tolerance of colonist B (FR-COL-17, FR-COL-18).
const COLONIST_B_TOLERANCE: int = 1

## Id of starting colonist C (FR-COL-17).
const COLONIST_C_ID: String = "C"
## Build skill level of colonist C (FR-COL-17).
const COLONIST_C_BUILD_SKILL: int = 1
## Repair skill level of colonist C (FR-COL-17).
const COLONIST_C_REPAIR_SKILL: int = 0
## Production skill level of colonist C (FR-COL-17).
const COLONIST_C_PRODUCTION_SKILL: int = 2
## Environment tolerance of colonist C (FR-COL-17, FR-COL-18).
const COLONIST_C_TOLERANCE: int = 2


## The three starting colonists A, B and C, in that order (FR-COL-17).
## HP, satiety and stress keep the Colonist starting values (FR-COL-02).
static func createStartingColonists() -> Array[Colonist]:
	var colonists: Array[Colonist] = [
		_createColonist(COLONIST_A_ID, COLONIST_A_BUILD_SKILL, COLONIST_A_REPAIR_SKILL,
				COLONIST_A_PRODUCTION_SKILL, COLONIST_A_TOLERANCE),
		_createColonist(COLONIST_B_ID, COLONIST_B_BUILD_SKILL, COLONIST_B_REPAIR_SKILL,
				COLONIST_B_PRODUCTION_SKILL, COLONIST_B_TOLERANCE),
		_createColonist(COLONIST_C_ID, COLONIST_C_BUILD_SKILL, COLONIST_C_REPAIR_SKILL,
				COLONIST_C_PRODUCTION_SKILL, COLONIST_C_TOLERANCE),
	]
	return colonists


static func _createColonist(colonistId: String, build: int, repair: int,
		production: int, colonistTolerance: int) -> Colonist:
	var colonist := Colonist.new()
	colonist.id = colonistId
	colonist.buildSkill = build
	colonist.repairSkill = repair
	colonist.productionSkill = production
	colonist.tolerance = colonistTolerance
	return colonist
