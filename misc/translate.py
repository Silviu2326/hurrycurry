#!/usr/bin/python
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

import os
import re
from sys import argv
from string import Template

def load_ini(path):
    for line in open(path):
        line = line.strip()
        if line == "[hurrycurry]": continue
        if line == "": continue
        key, value = line.split("=", 1)
        yield key.strip(), value.strip()

def load_lang(lang):
    trmap = {}
    for key, value in load_ini(f"locale/{lang}.ini"):
        trmap[key] = value.replace("<","&lt;").replace(">","&gt;").replace("{_b}","").replace("{_b_end}","")
    return trmap

translations = {}
for entry in os.scandir("locale"):
    if not entry.is_file(): continue
    if not entry.name.endswith(".ini"): continue
    lang = entry.name.removesuffix(".ini")
    translations[lang] = load_lang(lang)

subs_mode = argv[1]
input_file = argv[2]

regex = {
    "desktop": r"(?m)^(\s*)(.*)\[LANG\]=(.*)$",
    "metainfo": r"(?m)^(\s*)<(.*)\s*xml:lang=\"LANG\"\s*>(.*)</.*>$",
}[subs_mode]
replacement = {
    "desktop": (Template("$w$key[$lang]=$value"), Template("$w$key=$value")),
    "metainfo": (Template("$w<$key xml:lang=\"$lang\">$value</$key>"), Template("$w<$key>$value</$key>")),
}[subs_mode]

def replace(m):
    w = m.group(1)
    key = m.group(2).strip()
    trkey = m.group(3).strip()
    localized = "\n".join([
        replacement[0].substitute(w=w, key=key, lang=lang, value=trmap[trkey])
        for lang, trmap in translations.items() if trkey in trmap
    ])
    fallback = replacement[1].substitute(w=w, key=key, value=translations["en"][trkey])
    return fallback + "\n" + localized

text = open(input_file).read()
text = re.sub(regex, replace, text)

if subs_mode == "metainfo":
    changelog = open(argv[3]).read()
    text = text.replace("CHANGELOG", changelog)

print(text)
