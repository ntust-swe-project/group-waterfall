## A production facility that needs one operator (FR-STN-05, FR-STN-06).
class_name ManualFacility
extends Facility

## The colonist operating this facility, or null.
var operator: Colonist = null


## Operating and nobody is operating it (IF-03). Skeleton only: not implemented yet.
func isAssignable() -> bool:
	return false
