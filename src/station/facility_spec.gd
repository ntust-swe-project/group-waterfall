## What a kind of facility is and costs (FR-STN-04, FR-STN-08, FR-STN-10).
## The values move to the config file later (NFR-07).
class_name FacilitySpec
extends RefCounted

## Identifier of the facility kind, for example "manual_farm".
var name: String
## One of the FacilityCategory values.
var category: int
## Supply reserved when building starts and spent when it ends (FR-STN-22).
var buildCost: int
## Supply produced per game day while operating (FR-STN-09).
var outputPerDay: int


func _init(p_name: String, p_category: int, p_buildCost: int, p_outputPerDay: int) -> void:
	name = p_name
	category = p_category
	buildCost = p_buildCost
	outputPerDay = p_outputPerDay
