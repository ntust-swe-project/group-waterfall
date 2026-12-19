## Internal crisis: one random operating facility is damaged (FR-CRI-05,
## FR-CRI-08; HW5 Part B design review #9).
##
## With ctx.station it picks from Station.getOperatingFacilities() and damages
## the pick through Station.damageFacilities() (SDS class-station-crisis).
## Without a station it keeps the HW5 behavior: it picks one of ctx.targets.
class_name EquipmentFailure
extends Crisis

## Ids of the equipment this crisis damaged (HW5, no station).
var damaged_ids: Array = []
## The facility that was hit, set by apply() when ctx.station is set.
var target: Facility = null


## Damages one target picked with the context's RNG.
## Returns false, and changes nothing, when there is no target.
## The station path is a skeleton: not implemented yet.
func apply(ctx: CrisisContext) -> bool:
	if ctx.targets.is_empty():
		return false
	var index := ctx.rng.randi_range(0, ctx.targets.size() - 1)
	damaged_ids.append(ctx.targets[index])
	return true
