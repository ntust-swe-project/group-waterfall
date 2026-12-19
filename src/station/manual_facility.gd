## A production facility that needs one operator (FR-STN-05, FR-STN-06).
class_name ManualFacility
extends Facility

## The colonist operating this facility, or null.
var operator: Colonist = null


## Operating and nobody is operating it (IF-03).
func isAssignable() -> bool:
	return isOperating() and operator == null


## Produces only while someone operates it (FR-STN-06, FR-STN-09).
func produce() -> int:
	return super() if operator != null else 0
