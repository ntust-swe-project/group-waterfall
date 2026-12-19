## Game flow: days, win and loss (SRS 3.1). PR A1 only adds what the opening
## state needs (TC-STN-02); ticking and failure checks come in PR A3.
class_name GameClock
extends RefCounted

## Opening supply (FR-STN-21). Moves to the config file later (NFR-07).
const START_SUPPLY := 10
## Where the opening facilities stand on the 8×8 map. Not next to each other,
## so chain damage (FR-STN-17) does not pass between them.
const START_FARM_POSITION := Vector2i(2, 3)
const START_COMM_POSITION := Vector2i(5, 4)

var day: int = 0
var station: Station = null


## Starts a run: day 1, a new Station with 10 supply, one manual farm and one
## communication facility, both built and undamaged (FR-CORE-01, FR-STN-19,
## FR-STN-21).
func startNewGame() -> void:
	day = 1
	station = Station.new(START_SUPPLY)
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), START_FARM_POSITION)
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.COMM), START_COMM_POSITION)
