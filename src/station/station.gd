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
## Integrity lost per point of damage: max(0, 100 − 0.2 × sum) (FR-STN-13).
const INTEGRITY_LOSS_PER_DAMAGE := 0.2
## Daily damage of a damaged facility, chain threshold and chain damage
## (FR-STN-17). These move to the config file later (NFR-07).
const DAILY_DECAY := 10
const CHAIN_THRESHOLD := 50
const CHAIN_DAMAGE := 5

## Integrity in percent, 0～100 (FR-STN-12). Updated by computeIntegrity().
var integrity: float = 100.0

## Rule values (NFR-07). Set by _init().
var config: GameConfig

var _stock: SupplyStock
## Every placed facility, built or not.
var _facilities: Array[Facility] = []
## Build reservations kept by the station until completeBuild() or cancelBuild().
var _buildReservations: Dictionary = {}


## Creates a station with [param initial_supply] units (FR-STN-21: 10 at the
## start of a run, read from the config file by the caller).
func _init(initial_supply: int, p_config: GameConfig = null) -> void:
	config = p_config if p_config != null else GameConfig.new()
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
##
func canBuild(spec: FacilitySpec) -> bool:
	return spec != null and _stock.available() >= spec.buildCost


## Reserves the build cost and places an unbuilt facility at [param position]
## (FR-STN-02, FR-STN-22). Returns null, reserving nothing, when the position is
## off the map, already taken, or supply is short.
func requestBuild(spec: FacilitySpec, position: Vector2i) -> Facility:
	if spec == null or not _isFree(position) or not canBuild(spec):
		return null
	var reservation: SupplyReservation = null
	if spec.buildCost > 0:
		reservation = _stock.reserve(spec.buildCost)
		if reservation == null:
			return null
	var facility := _place(spec, position)
	_buildReservations[facility] = reservation
	return facility


## Spends the build reservation and marks [param facility] built (FR-STN-22).
## Does nothing for a facility that has no pending build.
func completeBuild(facility: Facility) -> void:
	if not _buildReservations.has(facility):
		return
	var reservation: SupplyReservation = _buildReservations[facility]
	_buildReservations.erase(facility)
	if reservation != null:
		_stock.consume(reservation)
	facility.built = true
	computeIntegrity()


## Releases the build reservation and removes [param facility] (FR-STN-22).
## Does nothing for a facility that has no pending build.
func cancelBuild(facility: Facility) -> void:
	if not _buildReservations.has(facility):
		return
	var reservation: SupplyReservation = _buildReservations[facility]
	_buildReservations.erase(facility)
	if reservation != null:
		_stock.release(reservation)
	_facilities.erase(facility)
	facility._station = null


## Places an already built facility without spending supply: for the opening
## facilities (FR-STN-19, FR-STN-21) and for tests. Returns null when the
## position is off the map or taken.
func placeBuilt(spec: FacilitySpec, position: Vector2i) -> Facility:
	if spec == null or not _isFree(position):
		return null
	var facility := _place(spec, position)
	facility.built = true
	computeIntegrity()
	return facility


## The facility at [param position], built or not, or null.
func getFacilityAt(position: Vector2i) -> Facility:
	for facility in _facilities:
		if facility.position == position:
			return facility
	return null


## Repairs [param facility] and recomputes integrity (FR-STN-16).
## Repair costs no supply (FR-STN-23).
func completeRepair(facility: Facility) -> void:
	if facility == null:
		return
	facility.repair()
	computeIntegrity()


## Makes [param colonist] the operator of [param facility] (FR-STN-05).
## False when the facility is not a ManualFacility or not assignable.
func assignOperator(facility: Facility, colonist: Colonist) -> bool:
	if colonist == null or not facility is ManualFacility:
		return false
	var manual := facility as ManualFacility
	if not manual.isAssignable():
		return false
	manual.operator = colonist
	return true


## Removes the operator of [param facility] (FR-STN-06).
func releaseOperator(facility: Facility) -> void:
	if facility is ManualFacility:
		(facility as ManualFacility).operator = null


## max(0, 100 - 0.2 × sum of damage of built facilities) (FR-STN-12, 13;
## SDS class-station-crisis). Stores and returns it.
func computeIntegrity() -> float:
	var totalDamage := 0
	for facility in getBuiltFacilities():
		totalDamage += facility.damage
	integrity = maxf(0.0, 100.0 - INTEGRITY_LOSS_PER_DAMAGE * totalDamage)
	return integrity


## Built facilities with damage above 0 (FR-STN-14).
func getDamagedFacilities() -> Array[Facility]:
	return getBuiltFacilities().filter(func(f: Facility) -> bool: return f.damage > 0)


## Built facilities.
func getBuiltFacilities() -> Array[Facility]:
	return _facilities.filter(func(f: Facility) -> bool: return f.built)


## Built facilities that are operating.
func getOperatingFacilities() -> Array[Facility]:
	return _facilities.filter(func(f: Facility) -> bool: return f.isOperating())


## Built communication facilities (FR-STN-19, FR-STN-20), told apart by
## spec.name == FacilityCatalog.COMM.
func getCommFacilities() -> Array[Facility]:
	return getBuiltFacilities().filter(func(f: Facility) -> bool: return f.spec.name == FacilityCatalog.COMM)


## Number of built AUTO_PRODUCTION facilities (IF-08).
func getAutoCount() -> int:
	return getBuiltFacilities().filter(
		func(f: Facility) -> bool: return f.spec.category == FacilityCategory.AUTO_PRODUCTION).size()


## True when no communication facility is operating (FR-STN-20).
func isCommDown() -> bool:
	return getCommFacilities().all(func(f: Facility) -> bool: return not f.isOperating())


## Applies one crisis event: [param damages] maps Facility to damage amount.
## Recomputes integrity once, then calls onFacilityDamaged() for each facility
## whose damage went up (SDS class-station-crisis).
##
## One event never takes more than config.maxDropPerEvent integrity points:
## above that, every requested amount is scaled down in proportion, rounded
## down (FR-STN-18, SDS 附錄 C 第 8 條). Returns the damage actually added.
func damageFacilities(damages: Dictionary) -> int:
	# TODO(agent, PR A3): the per-event cap and the return value.
	var raised: Array[Facility] = []
	for facility: Facility in damages:
		var before := facility.damage
		facility.takeDamage(damages[facility])
		if facility.damage > before:
			raised.append(facility)
	_afterDamage(raised)
	return 0


## Emits repair_needed for [param facility] (FR-STN-16).
func onFacilityDamaged(facility: Facility) -> void:
	repair_needed.emit(facility)


## Day change: +10 to every damaged built facility, and +5 to each neighbor of
## a facility whose damage was 50 or more at the start of the day (d0), capped
## at 100 (FR-STN-17, SDS class-station-crisis). Every amount comes from d0,
## so the order of the facilities does not matter.
func dailyDecay() -> void:
	var built := getBuiltFacilities()
	var startDamage := {}
	for facility in built:
		startDamage[facility] = facility.damage
	var added := {}
	for facility in built:
		var d0: int = startDamage[facility]
		if d0 > 0:
			added[facility] = added.get(facility, 0) + DAILY_DECAY
		if d0 >= CHAIN_THRESHOLD:
			for neighbor in facility.neighbors():
				added[neighbor] = added.get(neighbor, 0) + CHAIN_DAMAGE
	var raised: Array[Facility] = []
	for facility: Facility in added:
		var before := facility.damage
		facility.takeDamage(added[facility])
		if facility.damage > before:
			raised.append(facility)
	_afterDamage(raised)


# Recomputes integrity once, then reports each facility whose damage went up.
func _afterDamage(raised: Array[Facility]) -> void:
	if raised.is_empty():
		return
	computeIntegrity()
	for facility in raised:
		onFacilityDamaged(facility)


# True when [param position] is on the map and no facility is there (FR-STN-01, 02).
func _isFree(position: Vector2i) -> bool:
	var onMap := position.x >= 0 and position.y >= 0 and position.x < MAP_SIZE.x and position.y < MAP_SIZE.y
	return onMap and getFacilityAt(position) == null


# Creates the Facility subclass for spec.category and adds it, not built yet.
func _place(spec: FacilitySpec, position: Vector2i) -> Facility:
	var facility: Facility
	match spec.category:
		FacilityCategory.MANUAL_PRODUCTION:
			facility = ManualFacility.new(spec, position)
		FacilityCategory.AUTO_PRODUCTION:
			facility = AutoFacility.new(spec, position)
		_:
			facility = FunctionFacility.new(spec, position)
	facility._station = weakref(self)
	_facilities.append(facility)
	return facility
