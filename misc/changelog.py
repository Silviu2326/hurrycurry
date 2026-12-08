
class Release:
    version: str
    date: str
    name: str
    entry: Entry

class Entry:
    text: str
    children: list[Entry]
    def __init__(self, text):
        self.text = text
        self.children = []

def parse_changelog(changelog: str) -> list[Release]:
    releases = []
    for line in changelog.splitlines():
        if len(line.strip()) == 0: continue
        if line.startswith("# "):
            heading = line.removeprefix("# ")
            version, rest = heading.strip().split(" ", 1)
            name, date = rest.split("<!--", 1)
            date = date.strip().removesuffix("-->").strip()
            name = name.strip()
            version = version.strip().removeprefix("v")
            releases.append(Release())
            releases[-1].version = version
            releases[-1].date = date
            releases[-1].name = name
            releases[-1].entry = Entry("")
            releases[-1].entry.children.append(Entry(""))
        elif line.startswith("## "):
            text = line.strip().removeprefix("## ")
            releases[-1].entry.children.append(Entry(text))
        elif line.startswith("-"):
            text = line.strip().removeprefix("- ")
            releases[-1].entry.children[-1].children.append(Entry(text))
        elif line.startswith("  -"):
            text = line.strip().removeprefix("- ")
            releases[-1].entry.children[-1].children[-1].children.append(Entry(text))
        else:
            def append_entry(e: Entry, s: str):
                if len(e.children) == 0: e.text += s
                else: append_entry(e.children[-1], s)
            append_entry(releases[-1].entry, line.strip())
    return releases
