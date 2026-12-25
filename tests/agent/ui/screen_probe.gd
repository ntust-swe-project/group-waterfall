# Helpers shared by the agent-written UI tests (Claude Code). Not a test suite.
class_name ScreenProbe
extends RefCounted

const SCENE := "res://src/ui/main_screen.tscn"


## A quiet run on [param screen]: the test moves time itself with advance(), and
## day 1 has no crisis. GameConfig.new() keeps the config file out.
static func start_quiet(screen: MainScreen, config: GameConfig = null) -> bool:
	screen.set_process(false)
	# Idle colonists stroll the same way in every test.
	var layer := screen.get_node("%ColonistLayer") as ColonistLayer
	layer.set_process(false)
	layer.random.seed = 3
	var used := config if config != null else GameConfig.new()
	# The tests know where the first facilities stand.
	used.randomStart = false
	# What the player of this computer has saved must not matter.
	screen.settingsPath = "user://no_settings.cfg"
	screen.startNewGame(1, used)
	if screen.session == null:
		return false
	screen.session.clock.crisisManager.currentWave = null
	screen.refresh()
	return true


## Presses [param button] the way a player can: nothing happens when it is
## missing, hidden or disabled. Headless runs have no real mouse.
static func press(button: BaseButton) -> bool:
	if button == null or button.disabled or not button.is_visible_in_tree():
		return false
	button.pressed.emit()
	return true


## Picks option [param index] of [param picker] as a player does.
static func choose(picker: OptionButton, index: int) -> void:
	picker.select(index)
	picker.item_selected.emit(index)


## Every visible text under [param root]: labels, buttons and list items.
static func texts(root: Node) -> PackedStringArray:
	var result := PackedStringArray()
	for node: Node in root.find_children("*", "Control", true, false):
		if not (node as Control).is_visible_in_tree():
			continue
		if node is Label:
			result.append((node as Label).text)
		elif node is Button:
			result.append((node as Button).text)
		elif node is ItemList:
			for i in (node as ItemList).item_count:
				result.append((node as ItemList).get_item_text(i))
	return result


static func label(screen: MainScreen, node_name: String) -> Label:
	return screen.get_node("%" + node_name) as Label
