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


func _init() -> void:
	category = CrisisCategory.EXTERNAL


## False, damaging nothing, when there is no built facility.
## The severity is the total damage: the target takes the larger half, the
## neighbors share the rest evenly, and any remainder goes to the target.
func apply(ctx: CrisisContext) -> bool:
	if ctx.station == null:
		return false
	target = pickFrom(ctx.station.getBuiltFacilities(), ctx.rng)
	if target == null:
		return false
	var neighbors := target.neighbors()
	var damages := {}
	var perNeighbor := 0
	if not neighbors.is_empty():
		perNeighbor = (severity / 2) / neighbors.size()
	for neighbor in neighbors:
		damages[neighbor] = perNeighbor
	damages[target] = severity - perNeighbor * neighbors.size()
	ctx.station.damageFacilities(damages)
	return true
