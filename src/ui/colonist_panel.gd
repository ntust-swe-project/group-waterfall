## The colonists: a button and the alerts of each (UI-02, UI-09), and the
## details of the picked one (UI-04, IF-04). The details leave out the current
## task and its priority on purpose (UI-05).
class_name ColonistPanel
extends VBoxContainer


## Shows [param colonists] from now on, with nobody picked.
func open(_colonists: Array) -> void:
	pass


## The button that picks the colonist [param colonistId], or null.
func buttonOf(_colonistId: String) -> Button:
	return null


## The alert text shown for the colonist [param colonistId] (UI-09).
func alertOf(_colonistId: String) -> String:
	return ""


## Updates the alerts and the details.
func refresh() -> void:
	pass
