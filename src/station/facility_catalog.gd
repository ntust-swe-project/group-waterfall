## The facility kinds the game offers (FR-STN-08).
## Skeleton: the specs and their values are decided in PR A1 and move to the
## config file in PR A3 (NFR-07).
class_name FacilityCatalog
extends RefCounted

const MANUAL_FARM := "manual_farm"
const AUTO_FARM := "auto_farm"
const COMM := "comm"


## Every facility kind, as FacilitySpec. Skeleton only: not implemented yet.
static func all() -> Array[FacilitySpec]:
	return []


## The spec named [param specName], or null. Skeleton only: not implemented yet.
static func get_spec(_specName: String) -> FacilitySpec:
	return null
