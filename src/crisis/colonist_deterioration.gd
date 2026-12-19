## Human crisis: one random living colonist receives a crisis of level 1～3
## for 30 seconds (FR-CRI-05, FR-CRI-09, IF-07). Its severity is the level.
##
## Calls Colonist.receiveCrisis(level, durationSeconds) (B's vitals branch).
class_name ColonistDeterioration
extends Crisis

const DURATION_SECONDS := 30.0

## 1～3 (FR-CRI-09).
var level: int = 1
var durationSeconds: float = DURATION_SECONDS
## The colonist that was affected, set by apply().
var target: Colonist = null


func _init() -> void:
	category = CrisisCategory.HUMAN


## False when no colonist in ctx.colonists is alive. Also false, with a
## warning, while Colonist has no receiveCrisis() yet: it comes with B's
## vitals branch (B2), so until then this crisis cannot take effect.
func apply(ctx: CrisisContext) -> bool:
	severity = level
	var alive := ctx.colonists.filter(func(colonist: Colonist) -> bool: return colonist.isAlive)
	var picked: Colonist = pickFrom(alive, ctx.rng)
	if picked == null:
		return false
	if not picked.has_method("receiveCrisis"):
		push_warning("Colonist.receiveCrisis() is not implemented yet (B2).")
		return false
	target = picked
	target.call("receiveCrisis", level, durationSeconds)
	return true
