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
extends Control
class_name Vote

@onready var game: Game = $"../../../Game"
@onready var title: Label = $Anim/SmartMarginContainer/Clip/VBoxContainer/MarginContainer/VBoxContainer/Title
@onready var initiated_by: Label = $Anim/SmartMarginContainer/Clip/VBoxContainer/MarginContainer/VBoxContainer/InitiatedBy
@onready var dpb: DoubleProgressBar = $Anim/SmartMarginContainer/Clip/VBoxContainer/MarginContainer/VBoxContainer/DoubleProgressBar
@onready var timeout_bar: ProgressBar = $Anim/SmartMarginContainer/Clip/VBoxContainer/TimeoutBar
@onready var anim: AnimationPlayer = $AnimationPlayer

var elapsed_time: float
var total_time: float

var vote_running := false
var visible_state := false
var in_screen_range := false

func _ready() -> void:
	game.vote_start.connect(start)
	game.vote_update.connect(update)
	game.vote_stop.connect(end)

func update(total: int, agree: int, reject: int):
	dpb.total = total
	dpb.left = agree
	dpb.right = reject
	dpb.queue_redraw()

func start(title_: String, initiated_by_: String, timeout: float):
	elapsed_time = 0
	total_time = timeout
	title.text = title_
	initiated_by.text = initiated_by_
	update(1, 0, 0)
	vote_running = true
	update_visible()

func end():
	vote_running = false
	update_visible()

func _process(delta: float) -> void:
	elapsed_time += delta
	timeout_bar.value = elapsed_time / total_time

func _input(_event: InputEvent) -> void:
	if Input.is_action_just_pressed("vote_agree"):
		game.mp.cast_vote(game.my_player_id, true)
	elif Input.is_action_just_pressed("vote_reject"):
		game.mp.cast_vote(game.my_player_id, false)

func update_visible():
	if vote_running:
		if visible_state and in_screen_range:
			set_visible_(false)
		if not visible_state and not in_screen_range:
			set_visible_(true)
	else:
		if visible_state:
			set_visible_(false)

func set_visible_(val: bool):
	visible_state = val
	if val:
		anim.queue("slide")
		visible = true
	else:
		anim.play_backwards("slide")
		await anim.animation_finished
		if anim.get_queue().is_empty():
			visible = false
