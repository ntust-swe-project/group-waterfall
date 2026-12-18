## A facility on the station map (FR-STN-12～17, IF-03).
## Damage is a percentage, 0～100.
class_name Facility
extends RefCounted

var spec: FacilitySpec
var position: Vector2i
## False while the BUILD task is not finished (FR-STN-02).
var built: bool = false
var damage: int = 0
## Set by Station when the facility is placed, so neighbors() can look it up.
var _station: WeakRef = null


func _init(p_spec: FacilitySpec, p_position: Vector2i) -> void:
	spec = p_spec
	position = p_position


## Built and damage below 100 (FR-STN-15, IF-03). Skeleton only: not implemented yet.
func isOperating() -> bool:
	return false


## Adds [param amount] damage, at most 100 in total. Skeleton only: not implemented yet.
func takeDamage(_amount: int) -> void:
	pass


## Sets damage back to 0 (FR-STN-16). Skeleton only: not implemented yet.
func repair() -> void:
	pass


## Built facilities next to this one, up, down, left or right (FR-STN-17).
## Skeleton only: not implemented yet.
func neighbors() -> Array[Facility]:
	return []


## Supply produced in one game day (FR-STN-06, 07, 09, 15).
## Skeleton only: not implemented yet.
func produce() -> int:
	return 0
