extends PanelContainer
class_name CafeOrderTicket

const RECIPE_ART := preload("res://gui/overlays/cafe/recipe_art.gd")

@onready var item_render: ItemRender = $Content/Body/ItemFrame/ViewportContainer/Viewport/ItemRender
@onready var portrait: TextureRect = $Content/Body/ItemFrame/Portrait
@onready var title_label: Label = $Content/Body/Details/Title
@onready var ingredient_row: HBoxContainer = $Content/Body/Details/Ingredients
@onready var timer_label: Label = $Content/Body/Details/TimeRow/Time
@onready var time_bar: ProgressBar = $Content/Body/Details/TimeRow/TimeBar

var seconds_remaining := 0.0
var seconds_initial := 1.0
var paused := false
var time_fill: StyleBoxFlat
var urgent := false

func _ready() -> void:
	time_fill = time_bar.get_theme_stylebox("fill").duplicate()
	time_bar.add_theme_stylebox_override("fill", time_fill)

func set_order(item_name: String, timeout_initial: float, timeout_remaining: float) -> void:
	portrait.texture = RECIPE_ART.dish(item_name)
	portrait.visible = portrait.texture != null
	$Content/Body/ItemFrame/ViewportContainer.visible = not portrait.visible
	if portrait.visible:
		item_render.remove_item()
	else:
		item_render.set_item(item_name)
	var contents: PackedStringArray = ItemFactory.ItemName.new(item_name).contents
	var toppings: Array[String] = []
	var ingredients: Array[String] = []
	for ingredient in contents:
		if not _ingredient_name(ingredient).is_empty():
			ingredients.append(ingredient)
		if ingredient != "baked-sliced-bun" and not _ingredient_name(ingredient).is_empty():
			toppings.append(ingredient)
	title_label.text = _spanish_name(toppings)
	for child in ingredient_row.get_children():
		child.queue_free()
	for ingredient in ingredients:
		var icon := TextureRect.new()
		icon.texture = RECIPE_ART.ingredient(ingredient)
		icon.custom_minimum_size = Vector2(21, 21)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.tooltip_text = _ingredient_name(ingredient)
		ingredient_row.add_child(icon)
	seconds_initial = maxf(timeout_initial, 1.0)
	seconds_remaining = maxf(timeout_remaining, 0.0)
	time_bar.max_value = seconds_initial
	_update_clock()

func set_paused(value: bool) -> void:
	paused = value

func _process(delta: float) -> void:
	if not paused and not Global.game_paused:
		seconds_remaining = maxf(seconds_remaining - delta, 0.0)
		_update_clock()

func _update_clock() -> void:
	var total := int(ceil(seconds_remaining))
	timer_label.text = "%d:%02d" % [total / 60, total % 60]
	time_bar.value = seconds_remaining
	var is_urgent := seconds_remaining / seconds_initial <= 0.25
	if urgent != is_urgent:
		urgent = is_urgent
		time_fill.bg_color = Color("bd5942") if urgent else Color("d9a43b")

func _spanish_name(toppings: Array[String]) -> String:
	if toppings.is_empty():
		return "Tostada"
	var names: Array[String] = []
	for ingredient in toppings:
		var name := _ingredient_name(ingredient)
		if not name.is_empty(): names.append(name)
	if names.is_empty():
		return "Tostada"
	if names.size() == 1:
		return "Tostada de " + names[0]
	var last: String = names.pop_back()
	return "Tostada de %s y %s" % [", ".join(names), last]

func _ingredient_name(ingredient: String) -> String:
	match ingredient:
		"baked-sliced-bun": return "pan tostado"
		"sliced-cheese": return "queso"
		"sliced-tomato": return "tomate"
		"sliced-carrot": return "zanahoria"
		"sliced-avocado": return "aguacate"
		"sliced-mushroom": return "champiñón"
		"cooked-egg": return "huevo"
		"seared-bacon": return "beicon"
		_: return ""
