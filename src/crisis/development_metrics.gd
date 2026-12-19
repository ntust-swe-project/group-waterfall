## What the station and the colonists report at the end of a day, for
## CrisisManager.evaluateDevelopment() (FR-CRI-11, IF-08).
class_name DevelopmentMetrics
extends RefCounted

var supply: int = 0
## Station integrity in percent, 0～100.
var integrity: float = 100.0
var autoCount: int = 0
var aliveColonists: int = 0


func _init(p_supply: int = 0, p_integrity: float = 100.0, p_autoCount: int = 0, p_aliveColonists: int = 0) -> void:
	supply = p_supply
	integrity = p_integrity
	autoCount = p_autoCount
	aliveColonists = p_aliveColonists
