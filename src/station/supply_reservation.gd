## One reservation of supply, handed out by [method Station.reserveSupply]
## (HW5 Part B design review #1, FR-STN-22, FR-STN-24).
##
## The holder (a BUILD or EAT task) keeps this object and gives it back to
## [method Station.consumeSupply] or [method Station.releaseSupply]. A
## reservation can be settled only once; after that both calls refuse it.
class_name SupplyReservation
extends RefCounted

## Units of supply held by this reservation.
var amount: int:
	get:
		return _amount

var _amount: int
var _settled: bool = false


func _init(p_amount: int) -> void:
	_amount = p_amount


## True once the reservation was consumed or released.
func isSettled() -> bool:
	return _settled


# Called by SupplyStock only. Returns false when already settled.
func _settle() -> bool:
	if _settled:
		return false
	_settled = true
	return true
