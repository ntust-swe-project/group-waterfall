## Always visible values and alerts: day, integrity, supply, communication and
## crisis (UI-01, UI-03, UI-08, UI-11, IF-05, IF-06).
class_name Hud
extends VBoxContainer

@onready var _day: Label = %DayLabel
@onready var _integrity: Label = %IntegrityLabel
@onready var _supply: Label = %SupplyLabel
@onready var _commAlert: Label = %CommAlert
@onready var _crisisAlert: Label = %CrisisAlert


## [param crisisText] describes a crisis that has already happened; "" hides
## the alert (FR-CRI-03).
func showState(day: int, station: Station, crisisText: String) -> void:
	var supply := station.getSupply()
	_day.text = "第 %d 天" % day
	_integrity.text = "太空站完整度 " + UiText.percent(station.computeIntegrity())
	_supply.text = "物資 %d（已預留 %d，可用 %d）" % [
		supply["total"], supply["reserved"], supply["available"]]
	_commAlert.visible = station.isCommDown()
	_crisisAlert.text = crisisText
	_crisisAlert.visible = crisisText != ""
