## A facility that produces nothing and needs no operator, such as
## communication (D-STN-1, FR-STN-19, FR-STN-20).
class_name FunctionFacility
extends Facility


## Function facilities never produce supply (FR-STN-04).
func produce() -> int:
	return 0
