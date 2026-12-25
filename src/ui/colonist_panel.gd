## The colonists: a button, the alerts and three bars of each (UI-02, UI-09), and the
## details of the picked one (UI-04, IF-04). The details leave out the current
## task and its priority on purpose (UI-05).
class_name ColonistPanel
extends VBoxContainer

const BAR_HP := "hp"
const BAR_SATIETY := "satiety"
const BAR_STRESS := "stress"

const _ENTRY_WIDTH := 220.0
const _BUTTON_HEIGHT := 56.0

var _colonists: Array = []
# GameSession.names.
var _names: Dictionary[String, String] = {}
# Colonist whose details are shown, or null.
var _picked: Colonist = null
# Colonist id -> { BAR_*: StatBar }.
var _bars: Dictionary = {}
# Colonist id -> the picture on its button.
var _portraits: Dictionary[String, ColonistSprite] = {}

@onready var _entries: HBoxContainer = %ColonistButtons
@onready var _detail: Control = %ColonistDetail
@onready var _body: Label = %BodyLabel
@onready var _mind: Label = %MindLabel
@onready var _skills: Label = %SkillLabel


## Shows [param colonists] from now on, with nobody picked. [param names] is
## GameSession.names.
func open(colonists: Array, names: Dictionary[String, String]) -> void:
	_colonists = colonists
	_names = names
	_picked = null
	_bars.clear()
	_portraits.clear()
	for entry in _entries.get_children():
		_entries.remove_child(entry)
		entry.queue_free()
	for colonist: Colonist in colonists:
		_entries.add_child(_newEntry(colonist))
		_showBars(colonist)


## The button that picks the colonist [param colonistId], or null.
func buttonOf(colonistId: String) -> Button:
	var index := _indexOf(colonistId)
	return null if index < 0 else _entries.get_child(index).get_child(0) as Button


## The picture on the button of the colonist [param colonistId], or null.
func portraitOf(colonistId: String) -> ColonistSprite:
	return _portraits.get(colonistId)


## The alert text shown for the colonist [param colonistId] (UI-09).
func alertOf(colonistId: String) -> String:
	var index := _indexOf(colonistId)
	return "" if index < 0 else (_entries.get_child(index).get_child(1) as Label).text


## The bar of the colonist [param colonistId] for [param stat]: BAR_HP,
## BAR_SATIETY or BAR_STRESS. Null when there is no such bar.
func barOf(colonistId: String, stat: String) -> StatBar:
	return _bars.get(colonistId, {}).get(stat)


## Updates the alerts and the details; the picked colonist's button stays down.
func refresh() -> void:
	for i in _colonists.size():
		(_entries.get_child(i).get_child(0) as Button).set_pressed_no_signal(_colonists[i] == _picked)
		(_entries.get_child(i).get_child(1) as Label).text = _alertText(_colonists[i])
		_showBars(_colonists[i])
		portraitOf(_colonists[i].id).pose = ColonistSprite.poseOf(_colonists[i])
	_detail.visible = _picked != null
	if _picked == null:
		return
	_body.text = "生理：HP %d、飽食度 %d" % [_picked.hp, _picked.satiety]
	_mind.text = "心理：壓力 %d" % _picked.stress
	_skills.text = "專長：建造 %d、維修 %d、生產 %d　環境耐受性 %d" % [
		_picked.buildSkill, _picked.repairSkill, _picked.productionSkill, _picked.tolerance]


# A button and, below it, the alert and the bars.
func _newEntry(colonist: Colonist) -> Control:
	var entry := VBoxContainer.new()
	entry.custom_minimum_size.x = _ENTRY_WIDTH
	var button := Button.new()
	button.text = _names[colonist.id]
	button.toggle_mode = true
	button.theme_type_variation = "PictureButton"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = _BUTTON_HEIGHT
	var portrait := ColonistSprite.new(colonist.id, Palette.colonist(_bars.size()))
	portrait.position = Vector2(14, _BUTTON_HEIGHT - ColonistSprite.SIZE.y - 4.0)
	button.add_child(portrait)
	_portraits[colonist.id] = portrait
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Palette.colonist(_bars.size()))
	button.pressed.connect(_pick.bind(colonist))
	entry.add_child(button)
	var alert := Label.new()
	alert.add_theme_color_override("font_color", Palette.DANGER)
	entry.add_child(alert)
	var bars := {
		BAR_HP: StatBar.new("HP", Palette.HP),
		BAR_SATIETY: StatBar.new("飽食", Palette.SATIETY),
		BAR_STRESS: StatBar.new("壓力", Palette.STRESS),
	}
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	for bar: StatBar in bars.values():
		rows.add_child(bar)
	entry.add_child(rows)
	_bars[colonist.id] = bars
	return entry


# The warning colors come on together with the alerts of _alertText().
func _showBars(colonist: Colonist) -> void:
	barOf(colonist.id, BAR_HP).showValue(colonist.hp, Colonist.MAX_HP, not colonist.isAlive)
	barOf(colonist.id, BAR_SATIETY).showValue(colonist.satiety, Colonist.MAX_SATIETY,
		colonist.satiety < Colonist.LOW_SATIETY_THRESHOLD)
	barOf(colonist.id, BAR_STRESS).showValue(colonist.stress, Colonist.MAX_STRESS, colonist.isCollapsed)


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
