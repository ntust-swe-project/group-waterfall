## A facility on the station map (FR-STN-12～17, IF-03).
## Damage is a percentage, 0～100.
class_name Facility
extends RefCounted

## Damage at which a facility stops (FR-STN-15).
const MAX_DAMAGE := 100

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


## Built and damage below 100 (FR-STN-15, IF-03).
func isOperating() -> bool:
	return built and damage < MAX_DAMAGE


## Adds [param amount] damage, at most 100 in total.
func takeDamage(amount: int) -> void:
	if amount <= 0:
		return
	damage = mini(MAX_DAMAGE, damage + amount)


## Sets damage back to 0 (FR-STN-16).
func repair() -> void:
	damage = 0


## Built facilities next to this one, up, down, left or right (FR-STN-17).
## Empty when the facility was not placed by a Station.
func neighbors() -> Array[Facility]:
	if _station == null:
		return []
	var station := _station.get_ref() as Station
	if station == null:
		return []
	var result: Array[Facility] = []
	for offset: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var other := station.getFacilityAt(position + offset)
		if other != null and other.built:
			result.append(other)
	return result


## Supply produced in one game day (FR-STN-06, 07, 09, 15): outputPerDay while
## operating, 0 otherwise. Subclasses add their own conditions.
func produce() -> int:
	return spec.outputPerDay if isOperating() else 0
