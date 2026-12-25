## The station: map, facilities, supply, integrity and communication
## (SRS 3.2, SDS class-station-crisis).
##
## Station stays the only entry to the supply stock (SDS D1). It does not
## depend on TaskDispatcher: it emits repair_needed instead (SDS 附錄 A 第 2 條).
class_name Station
extends RefCounted

## Emitted once for each facility whose damage went up (FR-STN-16, IF-03).
signal repair_needed(facility: Facility)

## Size of the only map (FR-STN-01).
const MAP_SIZE := Vector2i(8, 8)
## Where the crew quarters are unless the run picks another cell.
const DEFAULT_QUARTERS := Vector2i(4, 3)

## Integrity in percent, 0～100 (FR-STN-12). Updated by computeIntegrity().
var integrity: float = 100.0

## The cell of the crew quarters (FR-STN-28). It is part of the map from the
## start and no Facility: free, never damaged and not counted anywhere.
var quarters: Vector2i = DEFAULT_QUARTERS

## Rule values (NFR-07): integrity loss per damage, the per-event cap and
## chain damage. Set by _init().
var config: GameConfig

var _stock: SupplyStock
## Every placed facility, built or not.
var _facilities: Array[Facility] = []
## Build reservations kept by the station until completeBuild() or cancelBuild().
var _buildReservations: Dictionary = {}
## Waste from production that no recycler has cleared yet (FR-STN-25).
var _waste: int = 0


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


## Adds one day of production to the supply and returns the amount
## (FR-STN-09, SDS 附錄 A 第 5 條). Each built facility gives produce(): 0 for a
## manual farm with no operator, a stopped facility or a function facility
## (FR-STN-06, 15). Unbuilt facilities give nothing. GameClock calls this at
## each day end, before dailyDecay().
##
## Every facility that produced also leaves config.wastePerFacility waste
## (FR-STN-25); then every operating recycler clears up to
## config.recyclePerDay of it (FR-STN-26).
func collectProduction() -> int:
	var amount := 0
	var recycled := 0
	for facility in getBuiltFacilities():
		var output := facility.produce()
		amount += output
		if output > 0:
			_waste += config.wastePerFacility
		if facility.spec.name == FacilityCatalog.RECYCLER and facility.isOperating():
			recycled += config.recyclePerDay
	_waste = maxi(0, _waste - recycled)
	_stock.add(amount)
	return amount


## Units of waste on the station (FR-STN-25).
func getWaste() -> int:
	return _waste


## How many facilities the waste there is now damages at a day end: one for
## every config.wastePerHit units, at most all built ones (FR-STN-27).
func wasteHits() -> int:
	return mini(_waste / maxi(1, config.wastePerHit), getBuiltFacilities().size())


## Waste damages wasteHits() facilities by config.wasteDamage, the least
## damaged ones first and the oldest first among equals (FR-STN-27). It goes
## through damageFacilities(), so one day of it stays within the cap of
## FR-STN-18. GameClock calls this at each day end, after dailyDecay(), so new
## damage does not decay in the same night.
func applyWasteDamage() -> void:
	var built := getBuiltFacilities()
	var order := range(built.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		return built[a].damage < built[b].damage or (built[a].damage == built[b].damage and a < b))
	var damages := {}
	for i in wasteHits():
		damages[built[order[i]]] = config.wasteDamage
	damageFacilities(damages)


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


## max(0, 100 - k × sum of damage of built facilities), k =
## config.integrityLossPerDamage, 0.2 by default (FR-STN-12, 13;
## SDS class-station-crisis). Stores and returns it.
func computeIntegrity() -> float:
	var totalDamage := 0
	for facility in getBuiltFacilities():
		totalDamage += facility.damage
	integrity = maxf(0.0, 100.0 - config.integrityLossPerDamage * totalDamage)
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
## One event never takes more than config.maxDropPerEvent integrity points
## (FR-STN-18, SDS 附錄 C 第 8 條): the event may add at most
## floor(maxDropPerEvent ÷ k) damage in all, 100 by default. Above that, every
## requested amount is scaled down in proportion and rounded down, and the
## points lost to rounding go one each to the largest remainders, so the
## event still adds exactly the cap. Returns the damage actually added (a
## facility never goes above 100).
func damageFacilities(damages: Dictionary) -> int:
	var amounts := _capEvent(damages)
	var added := 0
	var raised: Array[Facility] = []
	for facility: Facility in amounts:
		var before := facility.damage
		facility.takeDamage(amounts[facility])
		if facility.damage > before:
			added += facility.damage - before
			raised.append(facility)
	_afterDamage(raised)
	return added


## Emits repair_needed for [param facility] (FR-STN-16).
func onFacilityDamaged(facility: Facility) -> void:
	repair_needed.emit(facility)


## Day change: +10 to every damaged built facility, and +5 to each neighbor of
## a facility whose damage was 50 or more at the start of the day (d0), capped
## at 100 (FR-STN-17, SDS class-station-crisis); the three numbers come from
## config. Every amount comes from d0, so the order of the facilities does
## not matter. Not limited by the per-event cap: decay is not a crisis event.
func dailyDecay() -> void:
	var built := getBuiltFacilities()
	var startDamage := {}
	for facility in built:
		startDamage[facility] = facility.damage
	var added := {}
	for facility in built:
		var d0: int = startDamage[facility]
		if d0 > 0:
			added[facility] = added.get(facility, 0) + config.dailyDecay
		if d0 >= config.chainThreshold:
			for neighbor in facility.neighbors():
				added[neighbor] = added.get(neighbor, 0) + config.chainDamage
	var raised: Array[Facility] = []
	for facility: Facility in added:
		var before := facility.damage
		facility.takeDamage(added[facility])
		if facility.damage > before:
			raised.append(facility)
	_afterDamage(raised)


# [param damages] scaled down to the per-event cap of FR-STN-18; unchanged
# when the requested total is within it. Negative amounts count as 0.
func _capEvent(damages: Dictionary) -> Dictionary:
	var requested := 0
	for facility: Facility in damages:
		requested += maxi(0, damages[facility])
	var k := config.integrityLossPerDamage
	if k <= 0.0:
		return damages
	var cap := floori(config.maxDropPerEvent / k + 0.000001)
	if requested <= cap:
		return damages
	var scaled := {}
	var remainders := []
	var given := 0
	for facility: Facility in damages:
		var exact := float(maxi(0, damages[facility])) * cap / requested
		scaled[facility] = floori(exact)
		given += scaled[facility]
		remainders.append([exact - floori(exact), remainders.size(), facility])
	# Largest remainder first; ties keep the order of [param damages].
	remainders.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	for i in cap - given:
		var facility: Facility = remainders[i][2]
		scaled[facility] += 1
	return scaled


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
	return onMap and position != quarters and getFacilityAt(position) == null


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
