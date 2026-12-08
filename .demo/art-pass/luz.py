"""Write a double-sided shadow stencil of an olive branch in the horizontal plane."""
from pathlib import Path
from math import sin, cos, pi, hypot
from random import Random

rng = Random(48)
vertices, faces = [], []

def ribbon(points):
    start = len(vertices) + 1
    vertices.extend(points)
    for i in range(0,len(points)-2,2):
        faces.append((start+i,start+i+2,start+i+1))
        faces.append((start+i+1,start+i+2,start+i+3))

def stem(a,b,initial,final):
    dx,dz=b[0]-a[0],b[1]-a[1]
    length=hypot(dx,dz)
    nx,nz=-dz/length, dx/length
    ribbon([(x+nx*w*side,0,z+nz*w*side)
            for (x,z),w in [(a,initial),(b,final)] for side in (-1,1)])

def blade(x,z,angle,length,width):
    points=[]
    for i in range(7):
        t=i/6
        along=t*length
        bend=.16*length*t*t
        for side in (-1,1):
            normal=bend + side*width*sin(pi*t)**.78
            points.append((x+cos(angle)*along-sin(angle)*normal,
                           .025*sin(pi*t),z+sin(angle)*along+cos(angle)*normal))
    ribbon(points)

# Repeated forks carry pairs of narrow leaves. Gaps break up the shadow into flecks.
for fork in range(3):
    branch_angle = (-.60,.02,.63)[fork]
    origin=(-2.35,0.)
    for joint in range(6):
        a=branch_angle+.065*joint
        run=.67 if joint<4 else .56
        end=(origin[0]+run*cos(a),origin[1]+run*sin(a))
        stem(origin,end,.052-.006*joint,.048-.006*joint)
        for side in (-1,1):
            v=a+side*rng.uniform(.55,1.20)
            twig_start=(origin[0]+.32*run*cos(a),origin[1]+.32*run*sin(a))
            twig_len=rng.uniform(.51,.92)
            twig_end=(twig_start[0]+twig_len*cos(v),twig_start[1]+twig_len*sin(v))
            stem(twig_start,twig_end,.015,.004)
            for leaf_id in range(4):
                t=.2+leaf_id*.22
                for leaf_side in (-1,1):
                    blade(twig_start[0]+t*twig_len*cos(v),twig_start[1]+t*twig_len*sin(v),
                          v+leaf_side*rng.uniform(.41,1.05), rng.uniform(.26,.43),rng.uniform(.061,.105))
        origin=end
lines=['o OliveBranch']
lines += ['v %.5f %.5f %.5f'%v for v in vertices]
lines += ['f %d %d %d'%f for f in faces]
Path('client/map/cafe/models/sombra_olivo.obj').write_text('\n'.join(lines)+'\n',encoding='ascii')
