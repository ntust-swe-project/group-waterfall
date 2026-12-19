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
## Crises that took effect when the wave fired; fewer than crises.size() when
## a crisis had no target or the run was lost part way through the wave.
var appliedCount: int = 0
## How long a colonist crisis lasts, also when one stands in for a crisis
## with no target (FR-CRI-09, NFR-07). Set by CrisisManager.scheduleWave().
var colonistCrisisSeconds: float = ColonistDeterioration.DURATION_SECONDS


func _init(p_day: int = 0, p_triggerSecond: float = 0.0) -> void:
	day = p_day
	triggerSecond = p_triggerSecond


## Applies every crisis with [param ctx]; returns how many took effect.
## A crisis with no target is swapped for another kind that has one, with the
## same severity (SDS class-station-crisis: "沒有目標時改抽其他危機").
## Fires only once: later calls return 0.
##
## [param shouldStop], when valid, is called after each crisis; once it returns
## true the rest of the wave is skipped (seq-crisis: a run that is lost ends
## at once, FR-CORE-06). Skipped crises stay in crises but never took effect;
## appliedCount says how many did.
func trigger(ctx: CrisisContext, shouldStop: Callable = Callable()) -> int:
	if triggered:
		return 0
	triggered = true
	appliedCount = 0
	for i in crises.size():
		if crises[i].apply(ctx):
			appliedCount += 1
		else:
			var substitute := _substitute(crises[i], ctx)
			if substitute != null:
				crises[i] = substitute
				appliedCount += 1
		if shouldStop.is_valid() and shouldStop.call():
			break
	return appliedCount


## The first other crisis kind, in CrisisManager.allCrisisTypes() order, that
## takes effect; null when none does.
func _substitute(failed: Crisis, ctx: CrisisContext) -> Crisis:
	for crisis in CrisisManager.allCrisisTypes():
		if crisis.get_script() == failed.get_script():
			continue
		if crisis is ColonistDeterioration:
			(crisis as ColonistDeterioration).level = clampi(failed.severity, 1, 3)
			(crisis as ColonistDeterioration).durationSeconds = colonistCrisisSeconds
		else:
			crisis.severity = failed.severity
		if crisis.apply(ctx):
			return crisis
	return null
