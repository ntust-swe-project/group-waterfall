## The main loop of one run: clock, colonists and task dispatcher together.
##
## GameClock does not move colonists or tasks on itself, so step() does it
## here in a fixed order.
class_name GameSession
extends RefCounted

var clock: GameClock = null
## The same array the clock and the dispatcher use.
var colonists: Array = []
## Colonist id -> the name the player sees (UI-13).
var names: Dictionary[String, String] = {}
var dispatcher: TaskDispatcher = null


## Starts a run with the three starting colonists (FR-CORE-01, FR-COL-17) and
## one station shared by the clock and the dispatcher (IF-03). [param seed]
## and [param config] go to GameClock.startNewGame().
func startNewGame(seed: int = 0, config: GameConfig = null) -> void:
	clock = GameClock.new()
	clock.startNewGame(seed, config)
	colonists = ColonistFactory.createStartingColonists()
	clock.setColonists(colonists)
	var picked := ColonistNames.pick(colonists.size(), seed)
	names.clear()
	for i in colonists.size():
		names[colonists[i].id] = picked[i]
	dispatcher = TaskDispatcher.new(clock.station, colonists)


## Moves the run on by [param delta] seconds: the clock, the vitals of every
## colonist (FR-COL-04), work and delays (FR-CTL-04), self-care checks
## (FR-COL-13, FR-COL-28), farms without operator (FR-CTL-15), then dispatch (FR-CTL-03). Work handed out here
## starts to progress in the next step. Does nothing before startNewGame() or
## once the run has ended, also when the clock ends it in this step
## (FR-CORE-06).
func step(delta: float) -> void:
	if clock == null or clock.state != GameState.PLAYING:
		return
	clock.tick(delta)
	if clock.state != GameState.PLAYING:
		return
	for colonist: Colonist in colonists:
		colonist.updateVitals(delta)
	dispatcher.tick(delta)
	for colonist: Colonist in colonists:
		dispatcher.checkSelfCare(colonist.id)
	dispatcher.requestOperators()
	dispatcher.dispatch()
