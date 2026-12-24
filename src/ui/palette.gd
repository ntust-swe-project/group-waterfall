## Every color of the screen in one place.
class_name Palette
extends RefCounted

const SPACE_TOP := Color(0.02, 0.03, 0.09)
const SPACE_BOTTOM := Color(0.06, 0.05, 0.16)
const PANEL := Color(0.05, 0.08, 0.15, 0.86)
const PANEL_BORDER := Color(0.23, 0.42, 0.58, 0.75)
const FLOOR := Color(0.09, 0.13, 0.21, 0.96)
const FLOOR_SEAM := Color(0.20, 0.28, 0.40, 0.30)
const CORRIDOR := Color(0.17, 0.24, 0.35)
const TILE_BUILT := Color(0.11, 0.20, 0.30, 0.95)

const TEXT := Color(0.90, 0.94, 1.0)
const TEXT_DIM := Color(0.50, 0.56, 0.66)
const ACCENT := Color(0.42, 0.83, 1.0)
const GOOD := Color(0.42, 0.90, 0.58)
const WARNING := Color(1.0, 0.75, 0.32)
const DANGER := Color(1.0, 0.42, 0.36)

const HP := Color(0.40, 0.86, 0.54)
const SATIETY := Color(0.96, 0.72, 0.34)
const STRESS := Color(0.68, 0.56, 0.98)
const BAR_EMPTY := Color(0.02, 0.04, 0.09, 0.9)

const METAL := Color(0.62, 0.70, 0.80)
const METAL_DARK := Color(0.31, 0.38, 0.48)
const SOIL := Color(0.45, 0.30, 0.20)
const LEAF := Color(0.40, 0.82, 0.42)
const GLASS := Color(0.60, 0.88, 1.0, 0.20)

const _COLONISTS: Array[Color] = [
	Color(0.40, 0.80, 1.0), Color(1.0, 0.68, 0.32), Color(0.86, 0.60, 1.0)]


## The suit color of colonist number [param index]; also used on its button,
## so the player can tell who is who on the map.
static func colonist(index: int) -> Color:
	return _COLONISTS[posmod(index, _COLONISTS.size())]
