## External crisis: every operating facility that needs no operator (automated
## and function facilities) is damaged at once (FR-CRI-05, FR-CRI-15).
##
## Gets them from Station.getOperatingFacilities() and damages them all in one
## Station.damageFacilities() call. It draws no random number.
class_name SolarStorm
extends Crisis

## The facilities that were hit, set by apply().
var targets: Array[Facility] = []


func _init() -> void:
	category = CrisisCategory.EXTERNAL


## False, damaging nothing, when no such facility is operating.
## The severity is the total damage, shared evenly; what is left over goes one
## point each to the first facilities.
func apply(ctx: CrisisContext) -> bool:
	if ctx.station == null:
		return false
	var exposed := ctx.station.getOperatingFacilities().filter(
		func(f: Facility) -> bool: return not f is ManualFacility)
	if exposed.is_empty():
		return false
	var damages := {}
	for i in exposed.size():
		var share := severity / exposed.size() + (1 if i < severity % exposed.size() else 0)
		if share > 0:
			damages[exposed[i]] = share
			targets.append(exposed[i])
	ctx.station.damageFacilities(damages)
	return true
