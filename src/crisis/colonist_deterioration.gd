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


## False when no colonist in ctx.colonists is alive.
## Skeleton only: not implemented yet.
func apply(_ctx: CrisisContext) -> bool:
	return false
