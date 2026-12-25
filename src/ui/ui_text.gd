## Player-facing names for facilities, tasks, crises and results.
class_name UiText
extends RefCounted

const _FACILITY_NAMES := {
	FacilityCatalog.MANUAL_FARM: "人工農田",
	FacilityCatalog.AUTO_FARM: "自動化農田",
	FacilityCatalog.COMM: "通訊設施",
	FacilityCatalog.RECYCLER: "回收站",
}
const _TASK_KINDS := {
	TaskKind.BUILD: "建造",
	TaskKind.REPAIR: "維修",
	TaskKind.OPERATE: "操作",
	TaskKind.EAT: "進食",
	TaskKind.REST: "休息",
}
const _TASK_STATUSES := {
	TaskStatus.PENDING_DELAY: "指令送達中",
	TaskStatus.QUEUED: "排隊中",
	TaskStatus.WAITING: "等待",
	TaskStatus.MOVING: "前往中",
	TaskStatus.RUNNING: "進行中",
	TaskStatus.PAUSED: "已暫停",
	TaskStatus.COMPLETED: "已完成",
	TaskStatus.CANCELED: "已取消",
}
const _FAIL_REASONS := {
	FailReason.STATION_DESTROYED: "太空站毀損：完整度過低",
	FailReason.CONTACT_LOST: "失去聯繫：通訊中斷太久",
	FailReason.ALL_COLONISTS_DEAD: "全員死亡：沒有存活的殖民者",
}


static func facility(specName: String) -> String:
	return _FACILITY_NAMES.get(specName, specName)


static func cell(position: Vector2i) -> String:
	return "(%d, %d)" % [position.x, position.y]


## A game speed, such as "1 倍" or "2.5 倍".
static func speed(value: float) -> String:
	return ("%d 倍" if value == floorf(value) else "%.1f 倍") % value


## A facility or the crew quarters with its cell, or just the cell when
## nothing stands there.
static func place(station: Station, position: Vector2i) -> String:
	if position == station.quarters:
		return "居住艙 " + cell(position)
	var found := station.getFacilityAt(position)
	return cell(position) if found == null else facility(found.spec.name) + " " + cell(position)


## What stands in a cell of the map; empty when nothing does.
static func standingAt(station: Station, position: Vector2i) -> String:
	if position != station.quarters and station.getFacilityAt(position) == null:
		return ""
	return place(station, position)


## What [param colonist] is doing now.
static func activity(colonist: Colonist, station: Station) -> String:
	if not colonist.isAlive:
		return "死亡"
	if colonist.isCollapsed:
		return "心理崩潰"
	var task := colonist.currentTask
	if task == null or task.status != TaskStatus.RUNNING:
		return "閒晃"
	if task.isSelfCare():
		return taskKind(task.kind)
	return taskKind(task.kind) + " " + place(station, CommandPanel.cellOfTargetId(task.targetId))


## How [param colonist] is when the run ends (UI-19). A collapsed colonist is
## still alive (FR-CORE-10).
static func outcome(colonist: Colonist) -> String:
	if not colonist.isAlive:
		return "死亡"
	return "心理崩潰" if colonist.isCollapsed else "存活"


static func taskKind(kind: int) -> String:
	return _TASK_KINDS.get(kind, "")


static func taskStatus(status: int) -> String:
	return _TASK_STATUSES.get(status, "")


static func failReason(reason: int) -> String:
	return _FAIL_REASONS.get(reason, "")


## Whole percent, rounded down like Settlement.computeScore().
static func percent(value: float) -> String:
	return "%d%%" % floori(value + 0.000001)


## What a crisis that already took effect did, for UI-11. [param names] is
## GameSession.names.
static func crisis(happened: Crisis, names: Dictionary[String, String]) -> String:
	if happened is ColonistDeterioration:
		var victim := (happened as ColonistDeterioration).target
		return "殖民者狀態惡化" + ("" if victim == null else "（%s）" % names[victim.id])
	var text := ""
	var hit: Facility = null
	if happened is SolarStorm:
		return "太陽風暴（%d 座設施）" % (happened as SolarStorm).targets.size()
	if happened is MeteorStrike:
		text = "隕石撞擊"
		hit = (happened as MeteorStrike).target
	elif happened is CommInterference:
		text = "通訊干擾"
		hit = (happened as CommInterference).target
	elif happened is EquipmentFailure:
		text = "設備故障"
		hit = (happened as EquipmentFailure).target
	if hit != null:
		text += "（%s %s）" % [facility(hit.spec.name), cell(hit.position)]
	return text
