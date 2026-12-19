## The facility kinds the game offers (FR-STN-08).
## The values move to the config file in PR A3 (NFR-07).
class_name FacilityCatalog
extends RefCounted

const MANUAL_FARM := "manual_farm"
const AUTO_FARM := "auto_farm"
const COMM := "comm"

## Build cost and daily output. Farms pay back within 10 days (FR-STN-10) and
## the automated farm costs more than the manual one (FR-STN-11): decided
## 2026-12-18 for PR A1. The communication cost is not decided yet.
const MANUAL_FARM_COST := 4
const MANUAL_FARM_OUTPUT := 1
const AUTO_FARM_COST := 8
const AUTO_FARM_OUTPUT := 1
const COMM_COST := 6


## Every facility kind, as new FacilitySpec objects, with the costs and
## outputs of [param config] (NFR-07). TODO(agent, PR A3): use config.
static func all(config: GameConfig = null) -> Array[FacilitySpec]:
	return [
		FacilitySpec.new(MANUAL_FARM, FacilityCategory.MANUAL_PRODUCTION, MANUAL_FARM_COST, MANUAL_FARM_OUTPUT),
		FacilitySpec.new(AUTO_FARM, FacilityCategory.AUTO_PRODUCTION, AUTO_FARM_COST, AUTO_FARM_OUTPUT),
		FacilitySpec.new(COMM, FacilityCategory.FUNCTION, COMM_COST, 0),
	]


## The spec named [param specName], or null.
static func get_spec(specName: String, config: GameConfig = null) -> FacilitySpec:
	for spec in all(config):
		if spec.name == specName:
			return spec
	return null
