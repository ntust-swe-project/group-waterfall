## Picks the names of the colonists of one run (UI-13).
##
## Only the player sees names; the game itself keeps using Colonist.id.
class_name ColonistNames
extends RefCounted

const _NAMES: Array[String] = [
	"Anna", "Andy", "Bella", "Ben", "Cora", "Carl", "Daisy", "Dan", "Emma", "Eric",
	"Fiona", "Finn", "Gina", "Gus", "Hana", "Hugo", "Iris", "Ian", "Julia", "Jack",
	"Kate", "Kai", "Luna", "Leo", "Mia", "Max", "Nina", "Noah", "Olga", "Oscar",
	"Penny", "Paul", "Rosa", "Ryan", "Sara", "Sam", "Tina", "Tom", "Vera", "Victor",
	"Wendy", "Will", "Yuki", "Yuri", "Zoe", "Zack"]


## [param count] names that all start with a different letter, so the letter on
## a suit tells who it is. The same [param seed] gives the same names (NFR-08);
## the random source is its own, so names never change the crises of a run.
static func pick(count: int, seed: int) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("names %d" % seed)
	var left: Array[String] = _NAMES.duplicate()
	var result: Array[String] = []
	while result.size() < count and not left.is_empty():
		var picked: String = left[rng.randi_range(0, left.size() - 1)]
		result.append(picked)
		left = left.filter(func(other: String) -> bool: return other[0] != picked[0])
	return result
