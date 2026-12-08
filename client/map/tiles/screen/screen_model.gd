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
extends Node3D
class_name ScreenModel

var game: Game
var elapsed_time := 0.
var total_time := 0.

@onready var default: Control = $Display/ScreenViewport/ScreenInfo/MarginContainer/Motd
@onready var default_rtl: RichTextLabel = $Display/ScreenViewport/ScreenInfo/MarginContainer/Motd/RichTextLabel

@onready var vote: Control = $Display/ScreenViewport/ScreenInfo/MarginContainer/Vote
@onready var dpb: DoubleProgressBar = $Display/ScreenViewport/ScreenInfo/MarginContainer/Vote/DoubleProgressBar
@onready var timeout_bar: ProgressBar = $Display/ScreenViewport/ScreenInfo/TimeoutBar
@onready var subject: Label = $Display/ScreenViewport/ScreenInfo/MarginContainer/Vote/Subject
@onready var initiated_by: Label = $Display/ScreenViewport/ScreenInfo/MarginContainer/Vote/Initiator

func setup(game_: Game) -> void:
	game = game_
	game.vote_start.connect(start)
	game.vote_update.connect(update)
	game.vote_stop.connect(end)
	show_default()

func update(total: int, agree: int, reject: int):
	dpb.total = total
	dpb.left = agree
	dpb.right = reject
	dpb.queue_redraw()

func start(title_: String, initiated_by_: String, timeout: float):
	default.hide()
	vote.show()
	timeout_bar.show()
	elapsed_time = 0
	total_time = timeout
	subject.text = title_
	initiated_by.text = initiated_by_
	update(1, 0, 0)

func end():
	show_default()

func _process(delta: float) -> void:
	elapsed_time += delta
	timeout_bar.value = elapsed_time / total_time
	
	if game.players.has(game.my_player_id):
		var player: ControllablePlayer = game.players[game.my_player_id]
		var distance := player.character.global_position.distance_squared_to(global_position)
		var in_screen_range := distance < 40
		if in_screen_range != game.overlay_vote.in_screen_range:
			game.overlay_vote.in_screen_range = in_screen_range
			game.overlay_vote.update_visible()

func show_default():
	default.show()
	vote.hide()
	timeout_bar.hide()
	
	if game.server_motd == null:
		default_rtl.text = "[font_size=48][b]%s[/b]" % game.server_name
	else:
		default_rtl.text = "[font_size=48][b]%s[/b]\n\n%s[/font_size]" % [game.server_name, game.server_motd]

func _exit_tree() -> void:
	game.overlay_vote.in_screen_range = false
