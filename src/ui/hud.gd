## Always visible values and alerts: day, integrity, supply, communication and
## crisis (UI-01, UI-03, UI-08, UI-11, IF-05, IF-06).
class_name Hud
extends VBoxContainer


## [param crisisText] describes a crisis that has already happened; "" hides
## the alert (FR-CRI-03).
func showState(_day: int, _station: Station, _crisisText: String) -> void:
	pass
