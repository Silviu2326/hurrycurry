from changelog import parse_changelog, Entry

def print_entry(e: Entry):
    if len(e.children) > 0: print(f"<p><em>{e.text}</em></p>")
    else: print(f"<p>{e.text}</p>")
    for c in e.children: print_entry(c)

print("<releases>")
for r in parse_changelog(open("CHANGELOG.md").read()):
    print(f"""<release version="{r.version}" date="{r.date}" type="stable">""")
    print(f"<url>https://codeberg.org/hurrycurry/hurrycurry/releases/tag/v{r.version}</url>")
    print("<description>")
    print(f"<p><em>v{r.version} {r.name}</em></p>")
    for c in r.entry.children:
        if c.text != "": print(f"<p>{c.text}</p>")
        for c in c.children: print_entry(c)
    print("</description>")
    print("</release>")
print("</releases>")
    
