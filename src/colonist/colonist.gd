class_name Colonist
extends RefCounted

var id: String = ""
var hp: int = 100
var satiety: int = 30
var stress: int = 0
var buildSkill: int = 0
var repairSkill: int = 0
var productionSkill: int = 0
var tolerance: int = 0
var isAlive: bool = true
var isCollapsed: bool = false
var currentCrisisImpact: int = 0


## Work efficiency for [param taskKind] as a ratio, 1.0 = 100%
## (FR-COL-05, FR-COL-08, FR-COL-09, FR-COL-16, FR-COL-20, FR-COL-21).
func calculateEfficiency(_taskKind: int) -> float:
	return 1.0
