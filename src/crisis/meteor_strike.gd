## External crisis: one random built facility (function facilities included)
## and the facilities next to it are damaged (FR-CRI-05, FR-CRI-06).
##
## Picks from Station.getBuiltFacilities() with ctx.rng, gets the neighbors
## from Facility.neighbors(), and damages them all in one
## Station.damageFacilities() call (SDS class-station-crisis).
class_name MeteorStrike
extends Crisis

## The facility the meteor hit, set by apply().
var target: Facility = null


## False, damaging nothing, when there is no built facility.
## Skeleton only: not implemented yet.
func apply(_ctx: CrisisContext) -> bool:
	return false
