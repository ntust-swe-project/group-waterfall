## External crisis: every operating facility that needs no operator is damaged
## at once (FR-CRI-05, FR-CRI-15).
class_name SolarStorm
extends Crisis

## The facilities that were hit, set by apply().
var targets: Array[Facility] = []


func _init() -> void:
	category = CrisisCategory.EXTERNAL


func apply(_ctx: CrisisContext) -> bool:
	return false
