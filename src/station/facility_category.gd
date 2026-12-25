## Kinds of facility (FR-STN-04, D-STN-1).
class_name FacilityCategory
extends RefCounted

## MANUAL_PRODUCTION needs an operator, AUTO_PRODUCTION does not,
## FUNCTION produces no supply and needs no operator (communication, recycler).
enum { MANUAL_PRODUCTION, AUTO_PRODUCTION, FUNCTION }
