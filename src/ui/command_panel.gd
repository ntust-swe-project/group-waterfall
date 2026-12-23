## Where the player gives commands: pick a target on the map, then a priority,
## then what to do (FR-CTL-01, UI-06).
##
## Building calls Station.requestBuild() first, which reserves the supply and
## places the unbuilt facility, then submits the BUILD task for it (FR-STN-02,
## FR-STN-22). TaskDispatcher does not call requestBuild() itself.
class_name CommandPanel
extends VBoxContainer

## No cell is picked.
const NO_TARGET := Vector2i(-1, -1)

var target: Vector2i = NO_TARGET


## Works with [param session] from now on, with no target picked.
func open(_session: GameSession) -> void:
	pass


## Picks [param cell] and sets the priority back to 3 (UI-06).
func selectTarget(_cell: Vector2i) -> void:
	pass


## The build button of the facility kind [param specName], or null.
func buildButton(_specName: String) -> Button:
	return null


## Updates the target text and which buttons can be pressed.
func refresh() -> void:
	pass
