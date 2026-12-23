## The main loop of one run: clock, colonists and task dispatcher together.
##
## Skeleton only: the methods are empty until the main loop is implemented.
class_name GameSession
extends RefCounted

var clock: GameClock = null
var colonists: Array = []
var dispatcher: TaskDispatcher = null


func startNewGame(seed: int = 0, config: GameConfig = null) -> void:
	pass


func step(delta: float) -> void:
	pass
