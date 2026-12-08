from pathlib import Path
from textwrap import dedent

# The three cells share all anchor points, so a blink does not shift the face.
defs = """
<defs>
 <radialGradient id="muzzle" cx="46%" cy="36%" r="66%"><stop stop-color="#ffe3b3"/><stop offset=".71" stop-color="#edbf86"/><stop offset="1" stop-color="#e7b27e" stop-opacity="0"/></radialGradient>
 <radialGradient id="blush"><stop stop-color="#ec8271" stop-opacity=".94"/><stop offset=".66" stop-color="#e78166" stop-opacity=".81"/><stop offset="1" stop-color="#de795d" stop-opacity="0"/></radialGradient>
 <linearGradient id="eye" x2=".25" y2="1"><stop stop-color="#271b1b"/><stop offset=".62" stop-color="#412528"/><stop offset="1" stop-color="#754735"/></linearGradient>
 <linearGradient id="snout" x2=".18" y2="1"><stop stop-color="#694138"/><stop offset="1" stop-color="#372020"/></linearGradient>
</defs>"""
def expression(mood):
    layers = ['<ellipse cx="128" cy="147" rx="52" ry="34" fill="url(#muzzle)"/>']
    for x,d in [(49,1),(207,-1)]:
        layers.append(f'<g transform="translate({x},138) rotate({-d*10})"><ellipse rx="25" ry="16" fill="url(#blush)"/><ellipse cx="-4" cy="-4" rx="7" ry="2.1" fill="#ffa892" opacity=".60"/></g>')
    for x,d in [(85,1),(171,-1)]:
        layers.append(f'<g transform="translate({x} 105) scale({d} 1)">')
        layers.append('<path d="M-11,-23 Q-1,-31 9,-26" fill="none" stroke="#824a31" stroke-width="4.1" stroke-linecap="round"/>')
        if mood == 'open':
            layers.append('<ellipse cy="1" rx="10.9" ry="14.6" fill="url(#eye)"/><ellipse cx="-3" cy="-4.8" rx="3.7" ry="4.1" fill="#fff8de"/><circle cx="4.1" cy="8" r="1.65" fill="#f0c29a"/>')
        else:
            peak=-13 if mood=='happy' else -2
            layers.append(f'<path d="M-12,5 Q0,{peak} 12,4" fill="none" stroke="#482724" stroke-width="5.8" stroke-linecap="round"/>')
        layers.append('</g>')
    layers.append('<path d="M116 127 Q128 120 140 127 Q141 133 128 139 Q115 134 116 127Z" fill="url(#snout)"/><ellipse cx="124" cy="127" rx="4.1" ry="1.45" fill="#b9846c" opacity=".78"/>')
    layers.append('<path d="M128 138 L128 143 M128 143 Q120 150 112 144 M128 143 Q136 150 144 144" fill="none" stroke="#784536" stroke-width="2.1" stroke-linecap="round"/>')
    bottom = 179 if mood=='happy' else 169
    layers.append(f'<path d="M104,145 Q128,156 152,144 C146,{bottom} 113,{bottom+3} 104,145Z" fill="#4e2b2a"/>')
    layers.append(f'<path d="M117,{bottom-10} Q126,{bottom-19} 138,{bottom-12} Q131,{bottom} 117,{bottom-10}Z" fill="#e88b82"/>')
    for x,side in [(102,1),(154,-1)]:
        for dx,dy in [(0,0),(-5,3),(2,5)]:
            layers.append(f'<circle cx="{x+dx*side}" cy="{134+dy}" r="1.35" fill="#9f6847" opacity=".72"/>')
    return ''.join(layers)

svg='<svg xmlns="http://www.w3.org/2000/svg" width="768" height="256" viewBox="0 0 768 256">'+defs
for i,mood in enumerate(['open','blink','happy']):
    svg+=f'<g transform="translate({256*i} 0)">'+expression(mood)+'</g>'
svg+='</svg>'
Path('client/player/character/cafe_expresiones.svg').write_text(svg,encoding='utf8')
