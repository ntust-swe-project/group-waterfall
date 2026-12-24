## Time for things that only move on screen. With --time-scale the rules run
## faster, but pictures keep their speed: they stay visible, and they are not
## drawn more often (NFR-01).
class_name RealTime
extends RefCounted


## Real seconds for the [param delta] that Godot gives to _process().
static func seconds(delta: float) -> float:
	return delta / Engine.time_scale if Engine.time_scale > 0.0 else 0.0
