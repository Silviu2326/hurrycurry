# Hurry Curry! - a game about cooking
# Copyright (C) 2026 Hurry Curry! Contributors
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published by
# the Free Software Foundation, version 3 of the License only.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.
#
extends Menu
class_name MapSelector

var stops: Array[int] = []
var selected := 0
var step_delay := 0.0

func _ready() -> void:
	var maps: Array = data[0]
	var has_duos := maps.any(func(m): return int(m["players"]) == 2)
	var filters := ButtonGroup.new()
	%Duo.button_group = filters
	%All.button_group = filters
	%Duo.visible = has_duos
	%Duo.pressed.connect(show_route.bind(true))
	%All.pressed.connect(show_route.bind(false))
	%Back.pressed.connect(exit)
	%Prev.pressed.connect(step.bind(-1))
	%Next.pressed.connect(step.bind(1))
	%Village.stop_clicked.connect(visit)
	%View.gui_input.connect(on_world_input)
	%Enter.pressed.connect(enter_kitchen)
	%Current.button.pressed.connect(enter_kitchen)
	%Current.button.focus_mode = Control.FOCUS_NONE
	for control: Control in [%Duo, %All, %Back]:
		control.focus_neighbor_bottom = control.get_path_to(%Enter)
	%Enter.gui_input.connect(on_enter_input)
	Input.joy_connection_changed.connect(update_hint)
	update_hint()
	show_route(has_duos)
	super()
	focus_route()

func update_hint(_device := -1, _connected := false) -> void:
	%Hint.text = "c.map.village_pad" if not Input.get_connected_joypads().is_empty() else "c.map.village_keys"

func focus_route() -> void:
	if stops.is_empty():
		%Back.grab_focus()
	else:
		%Enter.grab_focus()

func show_route(duo: bool) -> void:
	var previous := stops[selected] if not stops.is_empty() else -1
	%Duo.set_pressed_no_signal(duo)
	%All.set_pressed_no_signal(not duo)
	stops.clear()
	var numbers: Array[int] = []
	var map_ids: Array[String] = []
	var maps: Array = data[0]
	for i in maps.size():
		if not duo or int(maps[i]["players"]) == 2:
			stops.append(i)
			numbers.append(i + 1)
			map_ids.append(maps[i]["name"])
	%Village.set_stops(numbers, map_ids)
	%Enter.focus_neighbor_top = %Enter.get_path_to(%Duo if duo else %All)
	%Enter.disabled = stops.is_empty()
	%Current.visible = not stops.is_empty()
	%Prev.disabled = true
	%Next.disabled = true
	if not stops.is_empty():
		visit(maxi(0, stops.find(previous)), true)
	focus_route()

func visit(index: int, immediate := false) -> void:
	if index < 0 or index >= stops.size():
		return
	selected = index
	var number := stops[index] + 1
	var m: Dictionary = data[0][stops[index]]
	var title := tr("c.map.level_name").format([number, m["display_name"]])
	%Current.setup(m["name"], title, int(m["difficulty"]), int(m["players"]))
	%Prev.disabled = index == 0
	%Next.disabled = index == stops.size() - 1
	%Village.visit(index, immediate)
	focus_route()

func step(direction: int) -> void:
	visit(selected + direction)

func on_world_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		%Village.pick_stop(event.position)

func on_enter_input(event: InputEvent) -> void:
	# Horizontal actions move the chef while vertical actions navigate the menu.
	if event.is_action("ui_left") or event.is_action("ui_right"):
		%Enter.accept_event()

func _process(delta: float) -> void:
	if covered or disabled or not %Enter.has_focus():
		step_delay = 0.0
		return
	var direction := int(Input.is_action_pressed("ui_right")) - int(Input.is_action_pressed("ui_left"))
	if direction == 0:
		step_delay = 0.0
		return
	step_delay -= delta
	if step_delay <= 0.0 or Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_right"):
		step(direction)
		step_delay = 0.3

func enter_kitchen() -> void:
	if stops.is_empty() or covered or disabled:
		return
	focus_route()
	var success = await submenu("res://gui/menus/map_selector/map_details_selector.tscn", [data[0][stops[selected]], data[1]])
	if success:
		exit()

func _menu_cover(state: bool):
	$OuterMargin.visible = not state
