## The facility kinds the game offers (FR-STN-08).
## Costs and outputs come from GameConfig (NFR-07).
class_name FacilityCatalog
extends RefCounted

const MANUAL_FARM := "manual_farm"
const AUTO_FARM := "auto_farm"
const COMM := "comm"
const RECYCLER := "recycler"

## Build costs come from the config file; a production facility's daily
## output is ceil(build cost ÷ payback days), so it pays back its cost within
## config.paybackDays days (FR-STN-10, NFR-07). The automated farm costs more
## than the manual one (FR-STN-11). Decided 2026-12-18 for PR A1; moved to the
## config file in PR A3.


## Every facility kind, as new FacilitySpec objects, with the costs and
## outputs of [param config] (NFR-07). Defaults when [param config] is null.
static func all(config: GameConfig = null) -> Array[FacilitySpec]:
	var c := config if config != null else GameConfig.new()
	return [
		FacilitySpec.new(MANUAL_FARM, FacilityCategory.MANUAL_PRODUCTION, c.manualFarmCost, _dailyOutput(c.manualFarmCost, c)),
		FacilitySpec.new(AUTO_FARM, FacilityCategory.AUTO_PRODUCTION, c.autoFarmCost, _dailyOutput(c.autoFarmCost, c)),
		FacilitySpec.new(COMM, FacilityCategory.FUNCTION, c.commCost, 0),
		FacilitySpec.new(RECYCLER, FacilityCategory.FUNCTION, c.recyclerCost, 0),
	]


## The spec named [param specName], or null.
static func get_spec(specName: String, config: GameConfig = null) -> FacilitySpec:
	for spec in all(config):
		if spec.name == specName:
			return spec
	return null


# Smallest daily output that earns back [param cost] within config.paybackDays.
static func _dailyOutput(cost: int, config: GameConfig) -> int:
	return ceili(float(cost) / maxi(1, config.paybackDays))
