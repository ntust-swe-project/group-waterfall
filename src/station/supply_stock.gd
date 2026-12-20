## The single supply stock of the station (FR-STN-24). Only [Station] calls it.
##
## Keeps 0 <= reserved <= total, and settles each [SupplyReservation] at most
## once, so a reservation consumed twice cannot eat into another task's
## reservation (HW5 Part B design review #1).
class_name SupplyStock
extends RefCounted

## Total supply F.
var total: int:
	get:
		return _total
## Reserved supply R.
var reserved: int:
	get:
		return _reserved

var _total: int
var _reserved: int = 0


func _init(initial_total: int) -> void:
	_total = initial_total


## Available supply A = F - R.
func available() -> int:
	return _total - _reserved


## Reserves [param amount] units. Returns null when [param amount] <= 0 or
## more than [method available]; the stock is then unchanged.
func reserve(amount: int) -> SupplyReservation:
	if amount <= 0 or amount > available():
		return null
	_reserved += amount
	return SupplyReservation.new(amount)


## Spends a reservation: F and R both drop by its amount. Returns false, and
## changes nothing, when [param reservation] is null or already settled.
func consume(reservation: SupplyReservation) -> bool:
	if reservation == null or not reservation._settle():
		return false
	_reserved -= reservation.amount
	_total -= reservation.amount
	return true


## Adds [param amount] units of new supply: F grows, R stays (FR-STN-09).
## Does nothing when [param amount] <= 0.
func add(amount: int) -> void:
	if amount > 0:
		_total += amount


## Gives a reservation back: only R drops. Returns false, and changes nothing,
## when [param reservation] is null or already settled.
func release(reservation: SupplyReservation) -> bool:
	if reservation == null or not reservation._settle():
		return false
	_reserved -= reservation.amount
	return true
