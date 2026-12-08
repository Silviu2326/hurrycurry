extends Control
class_name CafeHud

const ORDER_TICKET := preload("res://gui/overlays/cafe/order_ticket.tscn")

@onready var order_panel: PanelContainer = $Orders
@onready var order_list: VBoxContainer = $Orders/Margin/Content/Scroll/OrderList
@onready var clock_card: PanelContainer = $ClockCard
@onready var clock_label: Label = $ClockCard/Margin/Row/Clock
@onready var points_button: Button = $ClockCard/Margin/Row/Points
@onready var stats_panel: PanelContainer = $Stats
@onready var completed_label: Label = $Stats/Margin/Rows/Completed
@onready var failed_label: Label = $Stats/Margin/Rows/Failed
@onready var points_label: Label = $Stats/Margin/Rows/Points

var tickets: Dictionary[float, CafeOrderTicket] = {}
var paused := false
var warning := false
var target_scale := Vector2.ONE

func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	order_list.minimum_size_changed.connect(_layout, CONNECT_DEFERRED)
	clock_card.gui_input.connect(_on_clock_card_input)
	_layout()

func set_order(customer_id: float, item_name: String, timeout_initial: float, timeout_remaining: float) -> void:
	var ticket: CafeOrderTicket = tickets.get(customer_id)
	if ticket == null:
		ticket = ORDER_TICKET.instantiate()
		order_list.add_child(ticket)
		tickets[customer_id] = ticket
	ticket.set_order(item_name, timeout_initial, timeout_remaining)
	_refresh_count()

func clear_order(customer_id: float) -> void:
	var ticket: CafeOrderTicket = tickets.get(customer_id)
	if ticket != null:
		tickets.erase(customer_id)
		ticket.queue_free()
		_refresh_count()

func clear_orders() -> void:
	for ticket in tickets.values():
		ticket.queue_free()
	tickets.clear()
	_refresh_count()

func update_score(completed: int, failed: int, points: int) -> void:
	completed_label.text = "Servidos: %d" % completed
	failed_label.text = "Perdidos: %d" % failed
	points_label.text = "Puntos: %d" % points
	points_button.text = "%d pt" % points

func set_paused(value: bool) -> void:
	paused = value
	for ticket in tickets.values():
		ticket.set_paused(value)

func set_time(seconds: int) -> void:
	clock_label.text = "%02d:%02d" % [seconds / 60, seconds % 60]

func set_warning(value: bool) -> void:
	warning = value
	target_scale = Vector2(1.035, 1.035) if warning else Vector2.ONE
	clock_label.add_theme_color_override("font_color", Color("a94a35") if warning else Color(0.25, 0.14, 0.08))

func _process(delta: float) -> void:
	clock_card.scale = G.interpolate(clock_card.scale, target_scale, delta * 5.)

func _refresh_count() -> void:
	order_panel.visible = not tickets.is_empty()
	_layout()

func _layout() -> void:
	var viewport := get_viewport_rect().size
	var touch := Global.using_touch
	var panel_width := minf(248.0, viewport.x - 24.0)
	var top := 12.0 if not touch else 92.0
	var max_height := minf(180.0, viewport.y * 0.31)
	var ticket_content_height := 12.0 + order_list.get_combined_minimum_size().y
	order_panel.position = Vector2(12, top)
	order_panel.size = Vector2(panel_width, minf(max_height, ticket_content_height))
	order_panel.custom_minimum_size.x = panel_width
	order_panel.custom_minimum_size.y = 0
	var clock_width := minf(236.0, viewport.x - 32.0)
	clock_card.position = Vector2(viewport.x - clock_width - 16.0, 20)
	clock_card.size = Vector2(clock_width, 58)
	var stats_width := minf(236.0, clock_width - 20.0)
	stats_panel.position = Vector2(viewport.x - stats_width - 16.0, 98)
	stats_panel.size = Vector2(stats_width, 118)

func _on_points_pressed() -> void:
	stats_panel.visible = not stats_panel.visible

func _on_clock_card_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		stats_panel.visible = not stats_panel.visible
