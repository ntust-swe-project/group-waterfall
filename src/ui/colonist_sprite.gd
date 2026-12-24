## One colonist on the map, drawn in code (OOS-08: no art assets).
class_name ColonistSprite
extends Control

enum Pose { IDLE, BUILD, REPAIR, OPERATE, EAT, REST, COLLAPSED, DEAD }

var colonistId: String = ""
var pose: int = Pose.IDLE


## What [param colonist] is seen doing right now.
static func poseOf(_colonist: Colonist) -> int:
	return Pose.IDLE
