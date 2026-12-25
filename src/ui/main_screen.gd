## The one game scene (SRS 4.1): runs a GameSession and shows it.
##
## Every frame it moves the session on and hands the new state to the panels.
## No game rule lives here or in the panels: commands go to TaskDispatcher and
## Station, and the panels only read.
class_name MainScreen
extends Control

var session: GameSession = null
## How many times faster than normal the run goes (FR-CORE-16).
var speed := 1.0
## True while the pause menu is open (UI-15).
var isPaused := false

## What two buttons of the pause menu do. Tests replace them, so that no test
## leaves the scene or ends the game.
var openTitle: Callable = func() -> void: pass
var quitGame: Callable = func() -> void: pass

# How many waves of the run have had their effects.
var _playedWaves := 0

@onready var _game: Control = %Game
@onready var _speedSlider: HSlider = %SpeedSlider
@onready var _speedLabel: Label = %SpeedLabel
@onready var _hud: Hud = %Hud
@onready var _map: StationMap = %StationMap
@onready var _commands: CommandPanel = %CommandPanel
@onready var _colonists: ColonistPanel = %ColonistPanel
@onready var _damageList: Label = %DamageList
@onready var _tasks: TaskList = %TaskList
@onready var _layer: ColonistLayer = %ColonistLayer
@onready var _effects: CrisisEffects = %CrisisEffects
@onready var _settlement: SettlementScreen = %SettlementScreen


func _ready() -> void:
	theme = GameTheme.build()
	_map.cell_selected.connect(_commands.selectTarget)
	_commands.command_given.connect(refresh)
	_tasks.task_canceled.connect(refresh)
	_speedSlider.value_changed.connect(_setSpeed)
	_settlement.restart_requested.connect(func() -> void: startNewGame(randi()))
	startNewGame(randi())


func _process(delta: float) -> void:
	advance(delta * speed)


# Only the time goes faster: no rule value changes.
func _setSpeed(value: float) -> void:
	speed = value
	_layer.speed = value
	_speedLabel.text = "%s 倍" % (str(int(value)) if value == floorf(value) else "%.1f" % value)


## Starts a run and shows the main screen (FR-CORE-01, FR-CORE-15).
## [param seed] and [param config] go to GameSession.startNewGame().
func startNewGame(seed: int = 0, config: GameConfig = null) -> void:
	session = GameSession.new()
	session.startNewGame(seed, config)
	_map.clearSelection()
	_commands.open(session)
	_colonists.open(session.colonists, session.names)
	_tasks.open(session.dispatcher, session.clock.station, session.names)
	_layer.open(session.colonists, _map)
	_effects.open(_map, _layer, _game)
	_playedWaves = 0
	refresh()


## Moves the run on by [param delta] seconds and updates the screen.
func advance(delta: float) -> void:
	if session.clock.state != GameState.PLAYING:
		return
	session.step(delta)
	refresh()


## What the core flow gives the screen (IF-06). It has no remaining time
## (FR-CORE-04) and no pressure coefficient (FR-CRI-14): the panels never get
## the clock itself.
func coreInfo() -> Dictionary:
	var clock := session.clock
	return {
		"day": clock.day,
		"state": clock.state,
		"failReason": clock.failReason,
		"settlement": clock.settlement,
	}


## Shows the current state in every panel, or the settlement once the run has
## ended (FR-CORE-11, UI-07).
func refresh() -> void:
	var info := coreInfo()
	var ended: bool = info["state"] != GameState.PLAYING
	_game.visible = not ended
	_settlement.visible = ended
	if ended:
		_settlement.showResult(info)
		return
	var station := session.clock.station
	_hud.showState(info["day"], station, _crisisText(info["day"]))
	_map.showStation(station, session.dispatcher.getTasks())
	_commands.refresh()
	_colonists.refresh()
	_damageList.text = _damageText(station)
	_tasks.refresh()
	_layer.refresh()
	_playNewCrises()


# Only waves that have already fired are in history (FR-CRI-03).
func _playNewCrises() -> void:
	var history := session.clock.crisisManager.history
	while _playedWaves < history.size():
		_effects.play(history[_playedWaves])
		_playedWaves += 1


# The latest crises, while they still matter: on the day they happened, or as
# long as a colonist still suffers from one (UI-11). Only waves that have
# already fired are in history, so nothing is given away early (FR-CRI-03).
func _crisisText(day: int) -> String:
	var history := session.clock.crisisManager.history
	if history.is_empty():
		return ""
	var wave: Wave = history.back()
	var suffering := session.colonists.any(
		func(c: Colonist) -> bool: return c.isAlive and c.currentCrisisImpact > 0)
	if wave.day != day and not suffering:
		return ""
	return "危機發生：" + "、".join(wave.crises.map(
		func(crisis: Crisis) -> String: return UiText.crisis(crisis, session.names)))


# Every damaged facility with its damage (FR-STN-14, IF-05); empty without any.
func _damageText(station: Station) -> String:
	var lines := station.getDamagedFacilities().map(func(f: Facility) -> String:
		return "%s %s　損壞 %d%%%s" % [UiText.facility(f.spec.name), UiText.cell(f.position),
			f.damage, "" if f.isOperating() else "（停止運作）"])
	return "\n".join(lines)
