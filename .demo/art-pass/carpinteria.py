"""Model the cafe's painted joinery, glazed backsplash and potted herbs."""
from pathlib import Path
from math import atan2

# Geometry helpers, palette and glTF writer shared by the original cafe props.
exec(Path(".demo/art-pass/modelar.py").read_text(encoding="utf-8-sig").split("def tomato(")[0])
palette.update(teal="305d51", recess="234d46", bead="557760", amber="c99152",
               celadon="77988b", oyster="a9b4a0", laurel="648776", terracotta="b06746")

# A narrow oak capping has an undercut below it. Panels face the kitchen.
for x, inward in [(0.59, 1), (12.41, -1)]:
    middle = 4.52
    depth = 9.05
    rounded("teal", (x, .57, middle), (.51, 1.16, depth), .029)
    inner = x + inward * .25
    for section in range(8):
        z = .59 + section * 1.12
        rounded("recess", (inner, .60, z), (.029, .84, 1.01), .013)
        rounded("teal", (inner + inward * .012, .58, z), (.031, .76, .925), .014)
        rounded("bead", (inner + inward * .012, 1.025, z), (.03, .027, 1.018), .011)
    rounded("walnut", (x, 1.139, middle), (.53, .088, depth), .019)
    rounded("honey", (x, 1.199, middle), (.56, .082, depth + .02), .027)
    rounded("brass", (x + inward * .20, 1.241, middle), (.016, .004, depth - .04), .0015)
    for z in [2.25, 4.5, 6.75]:
        rounded("oak", (x, 1.241, z), (.49, .003, .016), .001)
        for offset in [-.16, .16]:
            oval("brass", (x + offset, 1.244, z + .049), (.012, .003, .012))

# The backsplash runs behind the sinks and ingredients, under the window sills.
rounded("recess", (6.5, .662, .793), (11.92, .67, .065), .017)
for row in range(3):
    for column in range(19):
        left = max(.55, .55 + (column - .5*(row%2))* .65)
        right = min(12.44, .55 + (column + 1 - .5*(row%2))* .65)
        if right-left < .08: continue
        material = rng.choice(["laurel","celadon","celadon","oyster","laurel"])
        rounded(material, ((left+right)*.5, .454 + row*.21, .836),
                (right-left-.012, .201, .042), .014)
rounded("oak", (6.5, .993, .82), (11.91, .045, .111), .014)
rounded("brass", (6.5, 1.020, .836), (11.91, .013, .089), .005)

# Keep the view and the walking area clear: these herbs grow on the outer rails.
for x,z in [(.59,3.42), (12.41,5.4)]:
    y = 1.243
    turned("terracotta",(x,y,z),[(.115,0),(.126,.025),(.159,.195),(.17,.20),(.170,.24),(.15,.244),(.146,.22)],28)
    turned("soil",(x,y+.222,z),[(.15,0),(.001,.003)],24)
    for shoot in range(12):
        angle = shoot*2.4
        height = rng.uniform(.18,.34)
        spread = rng.uniform(.045,.145)
        tip=(x+spread*cos(angle),y+.22+height,z+spread*sin(angle))
        tube("pine",[(x,y+.22,z),tip],.006,5)
        for k in range(3):
            t=.30+k*.25
            leaf((x+t*spread*cos(angle),y+.22+t*height,z+t*spread*sin(angle)),
                 rng.uniform(.08,.12),.023,angle+k*2.6,1.04,rng.choice(["sage","leaf","pine"]))
# Two jasmine vines trail from the lintel into the rear corners.
for origin, side in [(1.02, 1), (11.99, -1)]:
    for strand in range(4):
        points=[]
        for step in range(13):
            t=step/12
            x=origin+side*(strand*.13 + t*(.17 if strand%2 else -.28)+.065*sin(t*7+strand))
            y=2.29-.72*t-.31*t*t+strand*.023
            z=.76 + t*(.68+.36*(strand%3)) + .052*sin(t*7)
            points.append((x,y,z))
            if step < 2: continue
            for polarity in [-1,1]:
                yaw=(0 if side>0 else pi)+polarity*(.7+strand*.16)+t*.45
                leaf((x,y,z),rng.uniform(.18,.29),rng.uniform(.059,.084),yaw,
                     rng.uniform(.91,1.52),rng.choice(["leaf","pine","sage"]))
            if (step+2*strand)%7==0:
                flower((x,y+.018,z+.046),.052)
        tube("pine",points,.009,6)
save("carpinteria")
