## The one game scene (SRS 4.1): runs a GameSession and shows it.
##
## Every frame it moves the session on and hands the new state to the panels.
## No game rule lives here or in the panels: commands go to TaskDispatcher and
## Station, and the panels only read.
class_name MainScreen
extends Control

var session: GameSession = null


## Starts a run and shows the main screen (FR-CORE-01, FR-CORE-15).
## [param seed] and [param config] go to GameSession.startNewGame().
func startNewGame(_seed: int = 0, _config: GameConfig = null) -> void:
	pass


## Moves the run on by [param delta] seconds and updates the screen.
func advance(_delta: float) -> void:
	pass


## What the core flow gives the screen (IF-06). It has no remaining time
## (FR-CORE-04) and no pressure coefficient (FR-CRI-14): the panels never get
## the clock itself.
func coreInfo() -> Dictionary:
	return {}


## Shows the current state in every panel, or the settlement once the run has
## ended (FR-CORE-11, UI-07).
func refresh() -> void:
	pass
