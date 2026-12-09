## Abstract base of all crises (HW5 Part B design review #9).
##
## Subclasses override [method apply]. It returns true when the crisis took
## effect and false when it could not (for example there was no valid target).
class_name Crisis
extends RefCounted

## How strong the crisis is.
var severity: int = 1


## Applies the crisis to the world described by [param _ctx].
## The base class is abstract: it reports an error and returns false.
func apply(_ctx: CrisisContext) -> bool:
	push_error("Crisis.apply() is abstract; override it in a subclass.")
	return false
