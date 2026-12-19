## External crisis: one communication facility is damaged (FR-CRI-05, FR-CRI-07).
##
## Picks from Station.getCommFacilities() with ctx.rng and damages it through
## Station.damageFacilities() (SDS class-station-crisis).
class_name CommInterference
extends Crisis

## The communication facility that was hit, set by apply().
var target: Facility = null


func _init() -> void:
	category = CrisisCategory.EXTERNAL


## False, damaging nothing, when there is no communication facility.
## The whole severity goes to the one facility it hits.
func apply(ctx: CrisisContext) -> bool:
	if ctx.station == null:
		return false
	target = pickFrom(ctx.station.getCommFacilities(), ctx.rng)
	if target == null:
		return false
	ctx.station.damageFacilities({target: severity})
	return true
