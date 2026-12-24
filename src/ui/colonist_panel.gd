## The colonists: a button and the alerts of each (UI-02, UI-09), and the
## details of the picked one (UI-04, IF-04). The details leave out the current
## task and its priority on purpose (UI-05).
class_name ColonistPanel
extends VBoxContainer

const BAR_HP := "hp"
const BAR_SATIETY := "satiety"
const BAR_STRESS := "stress"

const _ENTRY_WIDTH := 220.0

var _colonists: Array = []
# Colonist whose details are shown, or null.
var _picked: Colonist = null

@onready var _entries: HBoxContainer = %ColonistButtons
@onready var _detail: Control = %ColonistDetail
@onready var _body: Label = %BodyLabel
@onready var _mind: Label = %MindLabel
@onready var _skills: Label = %SkillLabel


## Shows [param colonists] from now on, with nobody picked.
func open(colonists: Array) -> void:
	_colonists = colonists
	_picked = null
	for entry in _entries.get_children():
		_entries.remove_child(entry)
		entry.queue_free()
	for colonist: Colonist in colonists:
		_entries.add_child(_newEntry(colonist))


## The button that picks the colonist [param colonistId], or null.
func buttonOf(colonistId: String) -> Button:
	var index := _indexOf(colonistId)
	return null if index < 0 else _entries.get_child(index).get_child(0) as Button


## The alert text shown for the colonist [param colonistId] (UI-09).
func alertOf(colonistId: String) -> String:
	var index := _indexOf(colonistId)
	return "" if index < 0 else (_entries.get_child(index).get_child(1) as Label).text


## The bar of the colonist [param colonistId] for [param stat]: BAR_HP,
## BAR_SATIETY or BAR_STRESS. Null when there is no such bar.
func barOf(_colonistId: String, _stat: String) -> StatBar:
	return null


## Updates the alerts and the details; the picked colonist's button stays down.
func refresh() -> void:
	for i in _colonists.size():
		(_entries.get_child(i).get_child(0) as Button).set_pressed_no_signal(_colonists[i] == _picked)
		(_entries.get_child(i).get_child(1) as Label).text = _alertText(_colonists[i])
	_detail.visible = _picked != null
	if _picked == null:
		return
	_body.text = "生理：HP %d、飽食度 %d" % [_picked.hp, _picked.satiety]
	_mind.text = "心理：壓力 %d" % _picked.stress
	_skills.text = "專長：建造 %d、維修 %d、生產 %d　環境耐受性 %d" % [
		_picked.buildSkill, _picked.repairSkill, _picked.productionSkill, _picked.tolerance]


# A button and, below it, the alert.
func _newEntry(colonist: Colonist) -> Control:
	var entry := VBoxContainer.new()
	entry.custom_minimum_size.x = _ENTRY_WIDTH
	var button := Button.new()
	button.text = "殖民者 " + colonist.id
	button.toggle_mode = true
	button.pressed.connect(_pick.bind(colonist))
	entry.add_child(button)
	var alert := Label.new()
	alert.add_theme_color_override("font_color", Color(1.0, 0.5, 0.4))
	entry.add_child(alert)
	return entry


# Picks a colonist; picking the same one again closes the details.
func _pick(colonist: Colonist) -> void:
	_picked = null if _picked == colonist else colonist
	refresh()


func _indexOf(colonistId: String) -> int:
	return _colonists.find_custom(func(c: Colonist) -> bool: return c.id == colonistId)


func _alertText(colonist: Colonist) -> String:
	if not colonist.isAlive:
		return "死亡"
	var alerts := PackedStringArray()
	if colonist.satiety < Colonist.LOW_SATIETY_THRESHOLD:
		alerts.append("低飽食度")
	if colonist.isCollapsed:
		alerts.append("心理崩潰")
	return "、".join(alerts)
