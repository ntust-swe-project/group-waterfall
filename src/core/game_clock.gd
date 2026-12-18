## Game flow: days, win and loss (SRS 3.1). Skeleton: PR A1 only adds what the
## opening state needs (TC-STN-02); ticking and failure checks come in PR A3.
class_name GameClock
extends RefCounted

## Opening supply (FR-STN-21). Moves to the config file later (NFR-07).
const START_SUPPLY := 10

var day: int = 0
var station: Station = null


## Starts a run: day 1, a new Station with 10 supply, one manual farm and one
## communication facility (FR-CORE-01, FR-STN-19, FR-STN-21).
## Skeleton only: not implemented yet.
func startNewGame() -> void:
	pass
