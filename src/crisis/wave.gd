## The crises of one game day and the second they fire at (FR-CRI-01, 02;
## SDS class-station-crisis). Owned by CrisisManager.
class_name Wave
extends RefCounted

var day: int = 0
## Second of the day, in [0, 60) (FR-CORE-02, FR-CRI-02).
var triggerSecond: float = 0.0
## At least one crisis (FR-CRI-01).
var crises: Array[Crisis] = []
var triggered: bool = false


func _init(p_day: int = 0, p_triggerSecond: float = 0.0) -> void:
	day = p_day
	triggerSecond = p_triggerSecond


## Applies every crisis with [param _ctx]; returns how many took effect.
## Skeleton only: not implemented yet.
func trigger(_ctx: CrisisContext) -> int:
	return 0
