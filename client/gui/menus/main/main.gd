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

@onready var quit_button = $side/options/footer/quit
@onready var modes: VBoxContainer = $side/options/modes

func _ready():
	super()
	if OS.has_feature("web"):
		quit_button.hide()
		$side/options/modes/host.hide()
	ServerList.one_shot()

func _menu_music(): Sound.set_music("reflets-dans-leau", 3, false)

func _menu_cover(state):
	$side.visible = not state

func exit(exit_data = null):
	Sound.set_music(null)
	super(exit_data)

func _on_quit_pressed():
	quit()

func _on_about_pressed():
	submenu("res://gui/menus/main/about.tscn")

func _on_change_character_pressed():
	replace_menu("res://gui/menus/character.tscn", null, "res://gui/menus/main/main.tscn")

func _on_settings_pressed():
	submenu("res://gui/menus/settings/settings.tscn")

func _on_play_pressed():
	$side/options/first.hide()
	$side/options/footer.hide()
	modes.show()
	$side/options/modes/join.grab_focus()

func _on_back_pressed():
	modes.hide()
	$side/options/first.show()
	$side/options/footer.show()
	$side/options/first/play.grab_focus()

func exit_maybe():
	if modes.visible and popup == null and not disabled:
		_on_back_pressed()
	else:
		super()

func _on_join_pressed():
	submenu("res://gui/menus/main/play.tscn", "join")

func _on_host_pressed():
	submenu("res://gui/menus/main/play.tscn", "host")
