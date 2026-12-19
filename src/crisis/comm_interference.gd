## External crisis: one communication facility is damaged (FR-CRI-05, FR-CRI-07).
##
## Picks from Station.getCommFacilities() with ctx.rng and damages it through
## Station.damageFacilities() (SDS class-station-crisis).
class_name CommInterference
extends Crisis

## The communication facility that was hit, set by apply().
var target: Facility = null


## False, damaging nothing, when there is no communication facility.
## Skeleton only: not implemented yet.
func apply(_ctx: CrisisContext) -> bool:
	return false
