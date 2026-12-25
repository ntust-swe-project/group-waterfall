## The look of every button, list and panel, built from Palette so that the
## colors are defined only once.
class_name GameTheme
extends RefCounted

const FONT_SIZE := 24
## Room for the picture at the left of a "PictureButton".
const PICTURE_WIDTH := 66.0


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = FONT_SIZE
	theme.set_color("font_color", "Label", Palette.TEXT)
	theme.set_stylebox("panel", "PanelContainer", box(Palette.PANEL, Palette.PANEL_BORDER, 1, 8, Vector2(12, 8)))
	theme.set_type_variation("Card", "PanelContainer")
	theme.set_stylebox("panel", "Card", box(Palette.PANEL, Palette.PANEL_BORDER, 2, 14, Vector2(56, 36)))
	theme.set_type_variation("Tip", "PanelContainer")
	theme.set_stylebox("panel", "Tip", box(Color(Palette.PANEL, 1.0), Palette.ACCENT, 2, 8, Vector2(14, 6)))
	_addButtons(theme)
	_addLists(theme)
	_addLabels(theme)
	return theme


## A flat box with a border and round corners. [param margin] is the space
## between the box and what is in it.
static func box(fill: Color, border: Color, width: int, radius: int, margin: Vector2) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = fill
	result.border_color = border
	result.set_border_width_all(width)
	result.set_corner_radius_all(radius)
	result.content_margin_left = margin.x
	result.content_margin_right = margin.x
	result.content_margin_top = margin.y
	result.content_margin_bottom = margin.y
	return result


static func _addButtons(theme: Theme) -> void:
	var margin := Vector2(10, 5)
	var styles := {
		"normal": box(Color(0.12, 0.24, 0.37), Color(0.30, 0.55, 0.74), 1, 6, margin),
		"hover": box(Color(0.17, 0.33, 0.49), Palette.ACCENT, 1, 6, margin),
		"pressed": box(Color(0.16, 0.42, 0.60), Color.WHITE, 2, 6, margin),
		"disabled": box(Color(0.07, 0.10, 0.17, 0.8), Color(0.17, 0.23, 0.33), 1, 6, margin),
		"focus": StyleBoxEmpty.new(),
	}
	for type: String in ["Button", "OptionButton"]:
		for state: String in styles:
			theme.set_stylebox(state, type, styles[state])
		theme.set_color("font_color", type, Palette.TEXT)
		theme.set_color("font_disabled_color", type, Palette.TEXT_DIM)

	# Buttons with a picture at the left leave room for it.
	theme.set_type_variation("PictureButton", "Button")
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var roomy: StyleBoxFlat = styles[state].duplicate()
		roomy.content_margin_left = PICTURE_WIDTH
		theme.set_stylebox(state, "PictureButton", roomy)

	# The title screen shows its choice by the focus, so hovering looks normal.
	theme.set_type_variation("TitleButton", "Button")
	var plain := box(Palette.PANEL, Palette.PANEL_BORDER, 2, 8, margin)
	theme.set_stylebox("normal", "TitleButton", plain)
	theme.set_stylebox("hover", "TitleButton", plain)
	theme.set_stylebox("focus", "TitleButton", box(Color(Palette.ACCENT, 0.12), Palette.ACCENT, 4, 8, margin))


static func _addLists(theme: Theme) -> void:
	var selected := box(Color(0.16, 0.42, 0.60, 0.8), Palette.ACCENT, 1, 4, Vector2(4, 2))
	theme.set_stylebox("panel", "ItemList",
		box(Color(0.02, 0.04, 0.09, 0.7), Color(0.17, 0.26, 0.38), 1, 6, Vector2(6, 4)))
	theme.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	theme.set_stylebox("selected", "ItemList", selected)
	theme.set_stylebox("selected_focus", "ItemList", selected)
	theme.set_color("font_color", "ItemList", Palette.TEXT)
	theme.set_color("guide_color", "ItemList", Color(0.17, 0.26, 0.38, 0.6))
	theme.set_stylebox("panel", "PopupMenu",
		box(Color(0.07, 0.12, 0.21), Palette.PANEL_BORDER, 1, 6, Vector2(8, 6)))


# Label kinds, picked with theme_type_variation in the scene.
static func _addLabels(theme: Theme) -> void:
	theme.set_type_variation("Caption", "Label")
	theme.set_color("font_color", "Caption", Palette.ACCENT)
	theme.set_font_size("font_size", "Caption", 26)
	theme.set_type_variation("HudValue", "Label")
	theme.set_font_size("font_size", "HudValue", 32)
	theme.set_stylebox("normal", "HudValue",
		box(Palette.PANEL, Palette.PANEL_BORDER, 1, 8, Vector2(18, 0)))
	# A box of the same look that holds more than one control.
	theme.set_type_variation("HudBox", "PanelContainer")
	theme.set_stylebox("panel", "HudBox",
		box(Palette.PANEL, Palette.PANEL_BORDER, 1, 8, Vector2(18, 0)))
	theme.set_type_variation("HudText", "Label")
	theme.set_font_size("font_size", "HudText", 32)
	theme.set_stylebox("slider", "HSlider",
		box(Color(0.02, 0.04, 0.09), Color(0.30, 0.55, 0.74), 1, 4, Vector2(0, 5)))
	for state: String in ["grabber_area", "grabber_area_highlight"]:
		theme.set_stylebox(state, "HSlider", box(Palette.ACCENT, Palette.ACCENT, 0, 4, Vector2(0, 5)))
	_addTitle(theme)
	_addSections(theme)
	for alert: Array in [["DangerAlert", Palette.DANGER], ["WarningAlert", Palette.WARNING]]:
		var color: Color = alert[1]
		theme.set_type_variation(alert[0], "Label")
		theme.set_color("font_color", alert[0], color)
		theme.set_stylebox("normal", alert[0],
			box(Color(color, 0.16), Color(color, 0.8), 1, 6, Vector2(14, 0)))


# The cards of the side panel: each kind has its own color, a thick left edge
# and a title in that color.
static func _addSections(theme: Theme) -> void:
	var names := {
		SectionIcon.Kind.COMMAND: "Command", SectionIcon.Kind.CREW: "Crew",
		SectionIcon.Kind.DAMAGE: "Damage", SectionIcon.Kind.TASKS: "Task"}
	for kind: SectionIcon.Kind in names:
		var color := SectionIcon.colorOf(kind)
		var card := box(Color(Palette.PANEL.lerp(color, 0.05), 0.92), Color(color, 0.55), 1, 8, Vector2(14, 7))
		card.border_width_left = 6
		theme.set_type_variation(names[kind] + "Card", "PanelContainer")
		theme.set_stylebox("panel", names[kind] + "Card", card)
		theme.set_type_variation(names[kind] + "Title", "Label")
		theme.set_color("font_color", names[kind] + "Title", color)
		theme.set_font_size("font_size", names[kind] + "Title", 26)


# The name of the game: heavy letters with a deep shadow, and wide letters
# above it. The fonts come from the system, so there is no font file (OOS-08).
static func _addTitle(theme: Theme) -> void:
	var heavy := SystemFont.new()
	heavy.font_names = PackedStringArray(["Noto Sans TC", "Noto Sans CJK TC", "Microsoft JhengHei", "PingFang TC"])
	heavy.font_weight = 900
	theme.set_type_variation("TitleName", "Label")
	theme.set_font("font", "TitleName", heavy)
	theme.set_font_size("font_size", "TitleName", 156)
	theme.set_color("font_color", "TitleName", Color(0.97, 0.98, 1.0))
	theme.set_color("font_shadow_color", "TitleName", Color(0.09, 0.33, 0.56))
	theme.set_constant("shadow_offset_x", "TitleName", 7)
	theme.set_constant("shadow_offset_y", "TitleName", 8)
	theme.set_constant("line_spacing", "TitleName", 0)
	var wide := FontVariation.new()
	wide.base_font = heavy
	wide.spacing_glyph = 14
	theme.set_type_variation("TitleEnglish", "Label")
	theme.set_font("font", "TitleEnglish", wide)
	theme.set_font_size("font_size", "TitleEnglish", 34)
	theme.set_color("font_color", "TitleEnglish", Palette.WARNING)
