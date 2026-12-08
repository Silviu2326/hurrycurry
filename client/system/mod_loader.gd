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
class_name ModLoader
extends Node

static func init():
	var mod_path = Settings.read("gameplay.mod_path")
	if mod_path == "": return
	var files = list_pck(mod_path)
	for f in files:
		var mod_name = f.get_file().trim_suffix(".pck").trim_prefix("hurrycurry-").replace("-", "_")
		print("Loading mod \"%s\" from %s" % [mod_name, f])
		ProjectSettings.load_resource_pack(f)
		load("res://%s/entry.gd" % mod_name).new()

static func list_pck(path: String) -> Array:
	var files = []
	var da = DirAccess.open(path)
	if not da: return []
	da.list_dir_begin()
	while true:
		var filename = da.get_next()
		if filename == "": break
		if da.current_is_dir(): continue
		if not filename.ends_with(".pck"): continue
		files.push_back(path.path_join(filename))
	return files
