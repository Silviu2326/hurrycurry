extends RefCounted

const INGREDIENTS := preload("res://gui/overlays/cafe/ingredientes.webp")
const TOASTS := preload("res://gui/overlays/cafe/tostadas.webp")
const INGREDIENT_NAMES := [
	"baked-sliced-bun", "sliced-tomato", "sliced-cheese", "sliced-carrot",
	"sliced-avocado", "sliced-mushroom", "cooked-egg", "seared-bacon",
]
# Each key lists the ingredients on the plate in alphabetical order.
const RECIPES := [
	"baked-sliced-bun",
	"baked-sliced-bun,sliced-cheese",
	"baked-sliced-bun,sliced-cheese,sliced-tomato",
	"baked-sliced-bun,sliced-carrot,sliced-cheese",
	"baked-sliced-bun,sliced-avocado,sliced-tomato",
	"baked-sliced-bun,sliced-cheese,sliced-mushroom",
	"baked-sliced-bun,cooked-egg",
	"baked-sliced-bun,cooked-egg,seared-bacon",
]

static func ingredient(name_: String) -> Texture2D:
	return _cell(INGREDIENTS, INGREDIENT_NAMES.find(name_))

static func dish(item_name: String) -> Texture2D:
	if not item_name.begins_with("plate:"):
		return null
	var contents := ItemFactory.ItemName.new(item_name).contents
	contents.sort()
	return _cell(TOASTS, RECIPES.find(",".join(contents)))

static func _cell(sheet: Texture2D, index: int) -> Texture2D:
	if index < 0:
		return null
	var side := sheet.get_height() * 0.5
	var icon := AtlasTexture.new()
	icon.atlas = sheet
	icon.region = Rect2(index % 4 * side, floori(index / 4.0) * side, side, side)
	icon.filter_clip = true
	return icon
