## A horizontal bar for one value of a colonist (UI-04, UI-09), drawn in code
## (OOS-08: no art assets).
class_name StatBar
extends Control

var value: float = 0.0
var maxValue: float = 1.0
## True draws the bar in the warning color.
var isWarning: bool = false


## Shows [param p_value] out of [param p_maxValue] from now on.
func showValue(_p_value: float, _p_maxValue: float, _p_isWarning: bool = false) -> void:
	pass


## The filled part of the bar, 0～1.
func ratio() -> float:
	return 0.0
