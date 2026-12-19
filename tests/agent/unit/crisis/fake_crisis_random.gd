## Test double for CrisisRandom (agent tests): returns the smallest or the
## largest allowed value, or a queue of chosen indices (TC-CRI-02, TC-CRI-05).
extends CrisisRandom

enum Mode { MIN, MAX, QUEUE }

## The largest nextFloat() value used here. The true largest double below 1
## (1 − 2^-53) times 60 rounds to 60.0, so a correct implementation would fail.
const MAX_FLOAT := 1.0 - 1e-9

var mode: int
var indices: Array[int] = []


func _init(p_mode: int = Mode.MIN, p_indices: Array[int] = []) -> void:
	super(0)
	mode = p_mode
	indices = p_indices.duplicate()


func nextFloat() -> float:
	return MAX_FLOAT if mode == Mode.MAX else 0.0


func nextIndex(size: int) -> int:
	if mode == Mode.QUEUE and not indices.is_empty():
		return indices.pop_front()
	return size - 1 if mode == Mode.MAX else 0
