"""Loft one cloth awning: a pitched canopy rolls over the front bar into a scalloped hem."""
from pathlib import Path
from math import pi,sin,cos

columns, rows = 108, 12
lines = ["o Canvas", "s 1"]
coords=[]
for row in range(rows+1):
    for col in range(columns+1):
        u=col/columns
        pane=u*9
        belly=sin(pi*pane)**2
        x=(u-.5)*3.34
        if row<=7:
            t=row/7
            y=.207-.281*t+.055*sin(t*pi)-.026*belly*sin(t*pi)
            z=-.165+.739*t
            v=t*.66
        elif row<=9:
            t=(row-7)/2
            y=-.074-.052*(1-cos(t*pi*.5))
            z=.574+.052*sin(t*pi*.5)
            v=.66+.10*t
        else:
            t=(row-9)/3
            y=-.126-t*(.115+.083*belly)
            z=.626-.012*t+.017*belly*t
            v=.76+.24*t
        lines.append('v %.6f %.6f %.6f'%(x,y,z))
        coords.append('vt %.7f %.7f'%(u,1-v))
lines.extend(coords)
for r in range(rows):
    for c in range(columns):
        a=r*(columns+1)+c+1
        b=a+columns+1
        lines.append(f'f {a}/{a} {b}/{b} {b+1}/{b+1} {a+1}/{a+1}')
Path('client/map/cafe/models/toldo.obj').write_text('\n'.join(lines)+'\n')
