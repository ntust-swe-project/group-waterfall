## Short effects for crises that have already happened (UI-11): a meteor and
## its impact, sparks, radio noise and a flash. MainScreen calls play() only
## for waves in CrisisManager.history, so nothing shows before a crisis
## (FR-CRI-03).
class_name CrisisEffects
extends Control


## Effects land on the cells of [param map] and the pictures of [param layer].
func open(_map: StationMap, _layer: ColonistLayer) -> void:
	pass


## Plays the effects of every crisis of [param wave] that took effect.
func play(_wave: Wave) -> void:
	pass


## Moves the effects on by [param delta] seconds.
func advance(_delta: float) -> void:
	pass


## True while any effect is on screen.
func isActive() -> bool:
	return false


## The cells with an effect on them.
func hitCells() -> Array[Vector2i]:
	return []


## The ids of the colonists with an effect on them.
func hitColonists() -> Array[String]:
	return []
