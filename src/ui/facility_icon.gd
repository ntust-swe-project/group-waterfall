## The picture of one map cell, drawn in code behind the text of its button
## (OOS-08: no art assets).
class_name FacilityIcon
extends Control

## What the bar in the cell stands for.
enum Bar { NONE, BUILD, DAMAGE }

## FacilitySpec.name of the facility drawn, or "" for an empty cell.
var kind: String = ""
var bar: int = Bar.NONE
## The filled part of the bar, 0～1.
var barRatio: float = 0.0
## True while the facility does its job; only then does the picture move.
var isWorking: bool = false


## Draws [param facility] from now on; null draws an empty cell.
## [param buildProgress] is 0～1 and only matters before it is built.
func showFacility(_facility: Facility, _buildProgress: float) -> void:
	pass
