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
class_name ChatOpen

const CHAT_MESSAGE_SCENE = preload("res://gui/components/message/chat_message.tscn")

var send_history_idx := -1

@onready var messages_container: VBoxContainer = $PanelContainer/MarginContainer/VBoxContainer/ScrollContainerCustom/Messages
@onready var scroll_container: ScrollContainerCustom = $PanelContainer/MarginContainer/VBoxContainer/ScrollContainerCustom
@onready var game_menu: GameMenu = get_parent()
@onready var game: Game = game_menu.game
@onready var line_edit: LineEdit = $PanelContainer/MarginContainer/VBoxContainer/LineEdit
@onready var spectators: Label = $PanelContainer/MarginContainer/VBoxContainer/Spactators
@onready var join_game_to_chat: Label = $PanelContainer/MarginContainer/VBoxContainer/JoinGameToChat

func _ready() -> void:
	super()
	for i in game.text_message_history:
		add_message(i)

	game.text_message.connect(
		func message(m: Game.TextMessage):
			add_message(m)
	)
	game.join_state_updated.connect(join_state_updated)
	join_state_updated(game.join_state)
	game.spectator_count_updated.connect(update_chat_spectators)
	update_chat_spectators(game.spectator_count)

func add_message(message: Game.TextMessage):
	var chat_message: ChatMessage = CHAT_MESSAGE_SCENE.instantiate()
	messages_container.add_child(chat_message)
	chat_message.set_message(message.username, message.text, message.color)
	scroll_container.call_deferred("scroll_to_bottom")

func _input(event):
	if Input.is_action_just_pressed("ui_text_caret_up"):
		send_history_idx += 1
	if Input.is_action_just_pressed("ui_text_caret_down"):
		send_history_idx -= 1
	if (Input.is_action_just_pressed("ui_text_caret_up") or Input.is_action_just_pressed("ui_text_caret_down")) and not game.send_message_history.is_empty():
		if send_history_idx > -1:
			send_history_idx = clampi(send_history_idx, 0, game.send_message_history.size() - 1)
			line_edit.text = game.send_message_history[send_history_idx]
		else:
			send_history_idx = -1
			line_edit.text = ""
		line_edit.caret_column = line_edit.text.length()
		accept_event()
	super(event)

func _on_line_edit_text_submitted(new_text: String) -> void:
	if new_text != "":
		game.send_message_history.push_front(new_text)
		game.mp.send_chat(game.my_player_id, new_text)
	exit_maybe()

func update_chat_spectators(spectator_count: int):
	spectators.text = tr("c.chat.spectator_count").format([spectator_count])
	spectators.visible = spectator_count != 0 and game.join_state != Game.JoinState.SPECTATING

func join_state_updated(state: Game.JoinState):
	var spectating := state == Game.JoinState.SPECTATING
	line_edit.visible = not spectating
	join_game_to_chat.visible = spectating
