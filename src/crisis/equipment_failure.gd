## A crisis that breaks one piece of equipment (HW5 Part B design review #9).
class_name EquipmentFailure
extends Crisis

## Ids of the equipment this crisis damaged.
var damaged_ids: Array = []


## Damages one target picked with the context's RNG.
## Returns false, and changes nothing, when there is no target.
func apply(ctx: CrisisContext) -> bool:
	if ctx.targets.is_empty():
		return false
	var index := ctx.rng.randi_range(0, ctx.targets.size() - 1)
	damaged_ids.append(ctx.targets[index])
	return true
