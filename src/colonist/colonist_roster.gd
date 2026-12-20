## Living colonists, worked out in one place (SDS 4.1.1, 附錄 A 第 13 條).
## A collapsed colonist counts as alive (FR-CORE-10, FR-CRI-11, IF-08).
class_name ColonistRoster
extends RefCounted

static func alive(colonists: Array) -> Array:
	return colonists.filter(func(c: Colonist) -> bool: return c.isAlive)

static func aliveCount(colonists: Array) -> int:
	return alive(colonists).size()
