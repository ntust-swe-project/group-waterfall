## Abstract base of all crises (HW5 Part B design review #9, SDS
## class-station-crisis).
##
## Subclasses override [method apply]. It returns true when the crisis took
## effect and false when it could not (for example there was no valid target).
class_name Crisis
extends RefCounted

## How strong the crisis is. For a facility crisis it is the total damage it
## asks for, at most 100 (FR-STN-18); for ColonistDeterioration it is the level
## (FR-CRI-09). The wave intensity is the sum of its crises' severities (SRS 3.3).
var severity: int = 1
## CrisisCategory: EXTERNAL, INTERNAL or HUMAN (FR-CRI-05). Each subclass sets it.
var category: int = -1


## Applies the crisis to the world described by [param _ctx].
## The base class is abstract: it reports an error and returns false.
func apply(_ctx: CrisisContext) -> bool:
	push_error("Crisis.apply() is abstract; override it in a subclass.")
	return false
