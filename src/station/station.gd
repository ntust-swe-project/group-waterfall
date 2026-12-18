## The station: map, facilities, supply, integrity and communication
## (SRS 3.2, SDS class-station-crisis).
##
## Station stays the only entry to the supply stock (SDS D1). It does not
## depend on TaskDispatcher: it emits repair_needed instead (SDS 附錄 A 第 2 條).
class_name Station
extends RefCounted

## Emitted once for each facility whose damage went up (FR-STN-16, IF-03).
signal repair_needed(facility: Facility)

## Size of the only map (FR-STN-01). Moves to the config file later (NFR-07).
const MAP_SIZE := Vector2i(8, 8)

## Integrity in percent, 0～100 (FR-STN-12). Updated by computeIntegrity().
var integrity: float = 100.0

var _stock: SupplyStock
## Every placed facility, built or not.
var _facilities: Array[Facility] = []
## Build reservations kept by the station until completeBuild() or cancelBuild().
var _buildReservations: Dictionary = {}


## Creates a station with [param initial_supply] units (FR-STN-21: 10 at the
## start of a run, read from the config file by the caller).
func _init(initial_supply: int) -> void:
	_stock = SupplyStock.new(initial_supply)


## Reserves [param amount] units for a BUILD or EAT task. Returns the
## reservation, or null when there is not enough available supply.
func reserveSupply(amount: int) -> SupplyReservation:
	return _stock.reserve(amount)


## Settles [param reservation] by spending it. False when already settled.
func consumeSupply(reservation: SupplyReservation) -> bool:
	return _stock.consume(reservation)


## Settles [param reservation] by giving it back. False when already settled.
func releaseSupply(reservation: SupplyReservation) -> bool:
	return _stock.release(reservation)


## Supply as {total: F, reserved: R, available: A}.
func getSupply() -> Dictionary:
	return {"total": _stock.total, "reserved": _stock.reserved, "available": _stock.available()}


## True when available supply covers [param spec]'s build cost (FR-STN-03,
## FR-STN-24). Used by the UI to enable the build button (TC-UI-05).
## Skeleton only: not implemented yet.
func canBuild(_spec: FacilitySpec) -> bool:
	return false


## Reserves the build cost and places an unbuilt facility at [param position]
## (FR-STN-02, FR-STN-22). Returns null, reserving nothing, when the position is
## off the map, already taken, or supply is short. Skeleton only: not implemented yet.
func requestBuild(_spec: FacilitySpec, _position: Vector2i) -> Facility:
	return null


## Spends the build reservation and marks [param facility] built (FR-STN-22).
## Skeleton only: not implemented yet.
func completeBuild(_facility: Facility) -> void:
	pass


## Releases the build reservation and removes [param facility] (FR-STN-22).
## Skeleton only: not implemented yet.
func cancelBuild(_facility: Facility) -> void:
	pass


## Places an already built facility without spending supply: for the opening
## facilities (FR-STN-19, FR-STN-21) and for tests. Returns null when the
## position is off the map or taken. Skeleton only: not implemented yet.
func placeBuilt(_spec: FacilitySpec, _position: Vector2i) -> Facility:
	return null


## Repairs [param facility] and recomputes integrity (FR-STN-16).
## Repair costs no supply (FR-STN-23). Skeleton only: not implemented yet.
func completeRepair(_facility: Facility) -> void:
	pass


## Makes [param colonist] the operator of [param facility] (FR-STN-05).
## False when the facility is not a ManualFacility or not assignable.
## Skeleton only: not implemented yet.
func assignOperator(_facility: Facility, _colonist: Colonist) -> bool:
	return false


## Removes the operator of [param facility] (FR-STN-06). Skeleton only: not implemented yet.
func releaseOperator(_facility: Facility) -> void:
	pass


## max(0, 100 - 0.2 × sum of damage of built facilities) (FR-STN-12, 13;
## SDS class-station-crisis). Stores and returns it. Skeleton only: not implemented yet.
func computeIntegrity() -> float:
	return 0.0


## Built facilities with damage above 0 (FR-STN-14). Skeleton only: not implemented yet.
func getDamagedFacilities() -> Array[Facility]:
	return []


## Built facilities. Skeleton only: not implemented yet.
func getBuiltFacilities() -> Array[Facility]:
	return []


## Built facilities that are operating. Skeleton only: not implemented yet.
func getOperatingFacilities() -> Array[Facility]:
	return []


## Built communication facilities (FR-STN-19, FR-STN-20). Skeleton only: not implemented yet.
func getCommFacilities() -> Array[Facility]:
	return []


## Number of built AUTO_PRODUCTION facilities (IF-08). Skeleton only: not implemented yet.
func getAutoCount() -> int:
	return 0


## True when no communication facility is operating (FR-STN-20).
## Skeleton only: not implemented yet.
func isCommDown() -> bool:
	return false


## Applies one crisis event: [param damages] maps Facility to damage amount.
## Recomputes integrity once, then calls onFacilityDamaged() for each facility
## whose damage went up (SDS class-station-crisis). Skeleton only: not implemented yet.
func damageFacilities(_damages: Dictionary) -> void:
	pass


## Emits repair_needed for [param facility] (FR-STN-16). Skeleton only: not implemented yet.
func onFacilityDamaged(_facility: Facility) -> void:
	pass


## Day change: +10 to every damaged built facility, and +5 to each neighbor of
## a facility whose damage was 50 or more at the start of the day (d0), capped
## at 100 (FR-STN-17, SDS class-station-crisis). Skeleton only: not implemented yet.
func dailyDecay() -> void:
	pass
