## One piece of work for a colonist (SDS class-colonist-control).
## Only the fields B2 needs; the rest of the UML Task comes with B4.
class_name Task
extends RefCounted

var kind: int = TaskKind.BUILD
var status: int = TaskStatus.QUEUED
var progress: float = 0.0


func _init(p_kind: int = TaskKind.BUILD) -> void:
	kind = p_kind
