from pathlib import Path
from math import sin, cos, pi, sqrt
from collections import defaultdict
import io, json, struct, random, sys
import numpy as np
from PIL import Image

OUT = Path('client/map/cafe/models')
rng = random.Random(142)
P = np.array
TAU = 2*pi
palette = dict(walnut='885037', oak='bd7d45', honey='d69a5d', dark='543822', brass='dba552',
               ceramic='fff0d7', glaze='52897a', gold='f6b747', cushion='c45e53', ruby='c43b27',
               tomato='ec4b31', sage='7b9947', pine='406b3c', mint='a6b951', leaf='5a8239',
               ivory='fff0c7', cream='fff7eb', apricot='f4c27e', loafe='bb732f',
               crust='be783a', crumb='f6c574', cheese='f5c653', seed='ffc06c', pulp='eb7143',
               wine='af5146', iron='454338', oil='b3ae32', cork='bc8f63', soil='543d2d',
               pink='ec846e', flax='ffffff', olive='698020', egg='edc398', toastmark='98623a', glass='d6dfa0', avoflesh='e4d88e')
SAVE_ONLY = sys.argv[1] if len(sys.argv) > 1 else None
def lin(x):
    n = int(x,16)/255
    return n/12.92 if n<.04045 else ((n+.055)/1.055)**2.4
def unit(v):
    return v / max(np.linalg.norm(v),1e-10)
def jpeg(im):
    buf=io.BytesIO(); im.save(buf, format='JPEG',quality=92); return buf.getvalue()
Y,X = np.mgrid[0:256,0:256]/256
fiber=(np.sin(TAU*(Y*15+.4*np.sin(TAU*X)+.22*np.sin(TAU*Y*3)))+.6*np.sin(TAU*(Y*54+.55*np.sin(TAU*X))))*.034
patina=.94+fiber+.035*np.cos(TAU*(Y*3+X))+.015*np.random.default_rng(1).normal(size=X.shape)
wood=jpeg(Image.fromarray(np.uint8(np.clip(patina[:,:,None]*np.array([255,251,240]),0,255))))
band=((np.floor(X*8)%2)+(np.floor(Y*8)%2))/2
linen=jpeg(Image.fromarray(np.uint8(np.clip(((1-band[...,None])*np.array([255,237,205])+band[...,None]*np.array([204,83,74]))*(.985+.012*np.sin(X[...,None]*TAU*113)),0,255))))
data=defaultdict(list)
def emit(m, p, ns, uv, idx):
    data[m].append((np.array(p),np.array(ns),np.array(uv),np.array(idx)))
def surface(m, fn, rows, cols, flip=False, uvfun=None):
    p=np.array([[fn(i/rows,j/cols) for j in range(cols+1)] for i in range(rows+1)],float)
    # Cross product matches the vertex winding, including the end rows of rounded forms.
    du=np.gradient(p, axis=0); dv=np.gradient(p,axis=1)
    n=np.cross(du,dv); n/=np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9)
    if flip:n*=-1
    idx=[]
    for i in range(rows):
        for j in range(cols):
            a=i*(cols+1)+j;b=a+cols+1
            idx.extend([a,a+1,b,b,a+1,b+1] if flip else [a,b,a+1,b,b+1,a+1])
    uv=[uvfun(i/rows,j/cols,p[i,j]) if uvfun else (j/cols,i/rows) for i in range(rows+1) for j in range(cols+1)]
    emit(m,p.reshape(-1,3),n.reshape(-1,3),uv,idx)
def turned(m, center, profile, count=28, stretch=(1,1), waves=None,uvfun=None):
    c=np.array(center);sx,sz=stretch
    def fn(u,v):
        i=round(u*(len(profile)-1)); r,y=profile[i];a=v*TAU;dr,dy=waves(i,a) if waves else (0,0)
        return c+[(r+dr)*sx*cos(a),y+dy,(r+dr)*sz*sin(a)]
    surface(m,fn,len(profile)-1,count,False,uvfun)
def oval(m,c,s,angle=0):
    co,si=cos(angle),sin(angle)
    def fn(u,v):
        a=(u-.5)*pi*.99999;b=v*TAU
        x,y,z=cos(a)*cos(b)*s[0],sin(a)*s[1],cos(a)*sin(b)*s[2]
        return [c[0]+x*co-y*si,c[1]+x*si+y*co,c[2]+z]
    surface(m,fn,10,18)
def rounded(m,c,size,r=.025):
    # Six bevelled faces with explicit fillet normals.
    half=np.array(size)/2;r=min(r,min(half)*.85)
    c=np.array(c)
    for axis,other,last in [(0,1,2),(1,2,0),(2,0,1)]:
        for sign in [-1,1]:
            pts=[];ns=[];uv=[];idx=[]
            grid=lambda h:sorted(set([-h,-h+r*.42,-h+r, h-r,h-r*.42,h]))
            ys,zs=grid(half[other]),grid(half[last])
            for a in ys:
                for b in zs:
                    pp=np.zeros(3);pp[axis]=sign*half[axis];pp[other]=a;pp[last]=b
                    core=np.clip(pp,-half+r,half-r);n=unit(pp-core);pp=core+r*n
                    pts.append(c+pp);ns.append(n);uv.append(((pp[0] if axis!=0 else pp[2])*.85,(pp[2] if axis==1 else pp[1])*1.05))
            l=len(zs)
            for i in range(len(ys)-1):
                for j in range(l-1):
                    a=i*l+j;b=a+l
                    idx.extend([a,b,a+1,b,b+1,a+1] if sign>0 else [a,a+1,b,b,a+1,b+1])
            emit(m,pts,ns,uv,idx)
def tube(m,points,r,count=9):
    q=np.array(points,float)
    def fn(u,v):
        i=round(u*(len(q)-1));direction=unit(q[min(i+1,len(q)-1)]-q[max(i-1,0)])
        ref=np.array([0.,0.,1.]) if abs(direction[2])<.91 else np.array([0.,1.,0.])
        a=unit(np.cross(ref,direction));b=unit(np.cross(direction,a))
        return q[i]+r*(a*cos(TAU*v)+b*sin(TAU*v))
    surface(m,fn,len(q)-1,count,True)
def leaf(c,length,width,yaw,bend,m):
    x,y,z=c; dx,dz=sin(yaw),cos(yaw)
    def fn(u,v):
        spread=sin(u*pi)**.78*(2*v-1)*width
        depth=length*(.48*u+.26*u*u); h=length*(.79*u-bend*u*u)-abs(2*v-1)*sin(pi*u)*width*.29
        return [x+depth*dx+spread*dz,y+h,z+depth*dz-spread*dx]
    surface(m,fn,7,4)
def flower(c,r,pct=1):
    x,y,z=c
    for i in range(6):
        a=i*TAU/6
        oval('ivory',(x+r*.56*cos(a),y+.007,z+r*.56*sin(a)),(r*.52,r*.28,r*.52))
    oval('gold',(x,y+.02,z),(r*.42,r*.30,r*.42))
def sprigs(c,n=9,size=.23):
    x,y,z=c
    for i in range(n):
        a=i*2.4;leaf((x,y,z), size*rng.uniform(.76,1.15),size*.24,a,rng.uniform(.4,1.15),rng.choice(['pine','leaf','mint','sage']))
def save(name):
    if SAVE_ONLY and name != SAVE_ONLY:
        data.clear()
        return
    buff=bytearray();views=[];acs=[];mats=[];prims=[];textures=[];images=[];texturemap={}
    def block(bs,target=None):
        while len(buff)%4:buff.append(0)
        v=dict(buffer=0,byteOffset=len(buff),byteLength=len(bs));buff.extend(bs)
        if target:v['target']=target
        views.append(v);return len(views)-1
    def acc(arr,t,ct,kind,target):
        a=np.ascontiguousarray(arr,dtype=t)
        d=dict(bufferView=block(a.tobytes(),target),componentType=ct,count=len(a),type=kind)
        if kind=='VEC3':d.update(min=a.min(0).tolist(),max=a.max(0).tolist())
        acs.append(d);return len(acs)-1
    def tex(key,bs):
        if key not in texturemap:
            images.append(dict(bufferView=block(bs),mimeType='image/jpeg'))
            texturemap[key]=len(textures);textures.append(dict(source=len(images)-1))
        return texturemap[key]
    for m,parts in data.items():
        h=palette[m]; f=[lin(h[i:i+2]) for i in (0,2,4)]
        pbr=dict(baseColorFactor=f+[1],metallicFactor=.42 if m=='brass' else 0,roughnessFactor=.42 if m=='cheese' else (.26 if m=='glass' else (.36 if m in ('ceramic','glaze','oil','brass','tomato','ruby') else .76)))
        if m in ('oak','honey','walnut'):pbr['baseColorTexture']=dict(index=tex('oak',wood))
        if m=='flax':pbr['baseColorTexture']=dict(index=tex('linen',linen))
        mats.append(dict(name=m,pbrMetallicRoughness=pbr,doubleSided=m in ('leaf','mint','sage','pine','flax')))
        offset=0;inds=[]
        for pos,nor,uv,idx in parts:inds.append(idx+offset);offset+=len(pos)
        pos,nor,uv=[np.concatenate([p[i] for p in parts]) for i in range(3)]
        prims.append(dict(attributes=dict(POSITION=acc(pos,'<f4',5126,'VEC3',34962),NORMAL=acc(nor,'<f4',5126,'VEC3',34962),TEXCOORD_0=acc(uv,'<f4',5126,'VEC2',34962)),indices=acc(np.concatenate(inds),'<u4',5125,'SCALAR',34963),material=len(mats)-1))
    gltf=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name=name)],meshes=[dict(primitives=prims)],materials=mats,bufferViews=views,accessors=acs,buffers=[dict(byteLength=len(buff))])
    if textures:gltf.update(images=images,textures=textures)
    js=json.dumps(gltf,separators=(',',':')).encode();js+=b' '*(-len(js)%4);buff.extend(b'\0'*(-len(buff)%4))
    bs=struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(buff),0x004e4942)+buff
    (OUT/(name+'.glb')).write_bytes(b'glTF'+struct.pack('<II',2,len(bs)+12)+bs);data.clear()
    if SAVE_ONLY:
        raise SystemExit(0)


def tomato(c,r):
    x,y,z=c
    oval('tomato',c,(r,r*.9,r))
    for j in range(5):
        a=j*TAU/5;leaf((x,y+r*.78,z),r*.86,r*.14,a,.96,'pine')
    tube('leaf',[(x,y+r*.72,z),(x+r*.07,y+r*1.08,z)],r*.09)
def wheel(c,r):
    x,y,z=c
    turned('ruby',c,[(.001,0),(r*.96,.002),(r,.009),(r*.98,.025),(r*.87,.030),(.001,.030)],28)
    turned('tomato',c,[(.001,.026),(r*.80,.026),(r*.79,.029),(.001,.029)],28)
    for i in range(5):
        a=i*TAU/5
        oval('pulp',(x+r*.48*cos(a),y+.030,z+r*.48*sin(a)),(r*.29,.005,r*.24))
        oval('seed',(x+r*.55*cos(a),y+.034,z+r*.54*sin(a)),(r*.105,.003,r*.064))
def bread_slice():
    rx,rz=.205,.174

    def outline(angle, sx=1., sz=1.):
        c,s=cos(angle),sin(angle)
        return rx*sx*np.sign(c)*abs(c)**.68, rz*sz*np.sign(s)*abs(s)**.68

    # Rounded, uneven crust walls give the slice a real bread profile instead of a slab.
    crust_layers=[(.002,.91,.92),(.008,.98,.99),(.022,1.,1.),(.043,1.01,1.01),(.072,.98,.99),(.094,.91,.92)]
    def crust_side(u,v):
        p=u*(len(crust_layers)-1);i=min(int(p),len(crust_layers)-2);t=p-i
        y,sx,sz=[(1-t)*crust_layers[i][k]+t*crust_layers[i+1][k] for k in range(3)]
        x,z=outline(v*TAU,sx,sz)
        y+=.0015*sin(v*TAU*3+.4)*sin(pi*u)
        return [x,y,z]
    surface('crust',crust_side,24,56)

    # Soft, domed crumb sits inside the darker baked edge.
    def crumb_top(u,v):
        a=v*TAU;x,z=outline(a,.86,.87)
        x*=u;z*=u
        y=.087+.017*(1-u*u)+.0012*sin(a*5+u*2)*u
        return [x,y,z]
    surface('crumb',crumb_top,12,56,True)

    # Three narrow caramel marks make the toast look freshly pressed.
    for zoff,length in [(-.069,.235),(-.005,.28),(.061,.23)]:
        points=[]
        for i in range(9):
            u=i/8; x=(u-.5)*length
            points.append([x,.104-.012*(x/.18)**2,zoff+.018*x+.001*sin(u*pi)])
        tube('toastmark',points,.0048,7)

    # Melted cheese spreads over the crumb with soft waves and a few edge drips.
    melt_points=[-2.35,-.45,1.2]
    def droop(a):
        return sum(.017*max(cos(a-p),0.)**10 for p in melt_points)
    def cheese_edge(u,v):
        a=v*TAU
        wave=1+.045*sin(a*5+.7)+.018*sin(a*11)
        scale=.92+.08*u
        x,z=outline(a,.90*scale*wave,.89*scale*wave)
        low=.106-droop(a)
        high=.119-droop(a)
        return [x,(1-u)*low+u*high,z]
    surface('cheese',cheese_edge,3,56)
    def cheese_top(u,v):
        a=v*TAU
        wave=1+.045*sin(a*5+.7)+.018*sin(a*11)
        x,z=outline(a,.90*wave,.89*wave)
        return [u*x,.119-droop(a)*u**5+.001*sin(a*4+u*3)*u,z*u]
    surface('cheese',cheese_top,10,56,True)

    # Thick tomato rounds sit slightly proud of the cheese, with visible flesh and seeds.
    for x,z,r in [(-.064,-.048,.066),(.064,-.046,.068),(-.065,.047,.064),(.065,.050,.067)]:
        wheel((x,.120-droop(0)*.35,z),r)

    # Basil leaves finish the top with an unmistakable fresh green accent.
    for c,length,width,yaw in [((-.116,.157,-.095),.083,.030,-.55),((.113,.158,-.085),.088,.032,.63),((-.115,.156,.095),.078,.028,-2.45),((.105,.156,.10),.081,.029,2.4)]:
        leaf(c,length,width,yaw,.42,'pine' if yaw<0 else 'leaf')
        dx,dz=sin(yaw),cos(yaw)
        tube('sage',[c,(c[0]+dx*length*.58,c[1]+length*.43,c[2]+dz*length*.58)],.0028,6)
    save('tostada_de_la_casa')
bread_slice()

# A long, rounded worktop with turned feet, lower stretcher and a tea towel.
for x in [-1.28,1.28]:
 for z in [-.30,.30]:
    turned('walnut',(x,0,z),[(.061,.008),(.073,.03),(.058,.064),(.046,.20),(.072,.25),(.08,.265),(.065,.34),(.077,.405)],16)
rounded('walnut',(0,.152,0),(2.63,.064,.49),.022)
rounded('oak',(0,.364,0),(2.80,.14,.735),.025)
rounded('walnut',(0,.445,0),(2.97,.060,.88),.025)
rounded('honey',(0,.474,0),(3.01,.060,.91),.029)
for x in [-.93,0,.93]:
    rounded('walnut',(x,.365,.375),(.83,.119,.045),.012)
    oval('brass',(x,.375,.411),(.043,.035,.028))
# Gingham folds run around the front edge rather than intersecting the top.
def tea(u,v):
    path=[(-.34,.508),(-.15,.509),(.14,.51),(.39,.51),(.455,.50),(.47,.47),(.47,.40),(.47,.31),(.48,.24)]
    i=min(int(u*(len(path)-1)),len(path)-2);t=u*(len(path)-1)-i
    z,y=(1-t)*P(path[i])+t*P(path[i+1]);return [-.86+(v-.5)*.39,y+.007*sin(TAU*v*3),z+.012*sin(TAU*v*2)*u]
surface('flax',tea,16,12,False,lambda u,v,p:(v*.87,u*1.95))
# Dress the back corners; the centre of each counter remains usable.
turned('ceramic',(-1.18,.505,-.15),[(.095,0),(.12,.014),(.185,.08),(.19,.11),(.176,.116),(.136,.055),(.075,.020)],32)
for x,z,r in [(-1.23,-.11,.086),(-1.12,-.15,.092),(-1.24,-.215,.08),(-1.18,-.16,.075)]:
    tomato((x,.614+(r==.075)*.088,z),r)
turned('glass',(1.24,.51,-.19),[(.002,0),(.105,.008),(.13,.04),(.132,.145),(.125,.19),(.076,.235),(.044,.255),(.041,.31),(.047,.325)],28)
# Golden oil, stopper and a small cream label make the cruet read clearly from the play camera.
turned('oil',(1.24,.523,-.19),[(.002,0),(.098,.006),(.111,.036),(.111,.136),(.097,.17),(.002,.205)],28)
oval('oil',(1.24,.568,-.052),(.074,.039,.009))
rounded('flax',(1.24,.611,-.056),(.105,.080,.010),.012)
turned('cork',(1.24,.835,-.19),[(.032,0),(.043,.014),(.039,.052)],16)
turned('brass',(1.24,.847,-.19),[(.028,0),(.035,.014),(.030,.044),(.020,.052)],16)
sprigs((1.03,.506,-.18),6,.20)
save('mesa_de_preparacion')

# Two pieces of bentwood furniture. The skirt is a folded, double-sided textile.
turned('walnut',(0,0,0),[(.235,.014),(.24,.036),(.129,.076),(.076,.105),(.062,.22),(.095,.27),(.067,.32),(.084,.445),(.19,.47)],34)
turned('honey',(0,0,0),[(.50,.452),(.516,.47),(.517,.487),(.50,.504),(.001,.504)],48)
profile=[(.607,.315),(.613,.328),(.594,.375),(.573,.418),(.557,.47),(.546,.49),(.523,.507),(.472,.512),(.15,.513),(.0002,.513)]
def folds(i,a):
    strength=(1-min(i/7,1));return (strength*.024*sin(a*16)+strength*.009*cos(a*8),strength*.025*cos(a*12))
def gingham_uv(u,v,p):
    a=v*TAU; rad=profile[round(u*(len(profile)-1))][0]+.13*max(1-u*1.8,0)
    return (rad*cos(a)*2.2+.5,rad*sin(a)*2.2+.5)
turned('flax',(0,0,0),profile,112,waves=folds,uvfun=gingham_uv)
turned('ceramic',(-.14,.515,-.14),[(.054,0),(.073,.014),(.09,.068),(.082,.119),(.054,.145),(.043,.164),(.051,.172),(.049,.185)],28)
for i in range(6):
    a=i*2.4;x=-.14+.067*cos(a);z=-.14+.067*sin(a);y=.82+.055*sin(a*2)
    tube('pine',[(-.14,.67,-.14),(x,y,z)],.006)
    flower((x,y,z),.049)
sprigs((-.14,.693,-.14),6,.15)
save('mesa_con_mantel')

for x in [-.17,.17]:
 for z in [-.16,.16]:
    tube('oak',[(x*1.18,.01,z*1.2),(x*.92,.23,z*.94),(x,.316,z)],.027)
turned('walnut',(0,0,0),[(.17,.271),(.254,.30),(.255,.333),(.230,.351)],32)
turned('cushion',(0,0,0),[(.215,.331),(.235,.351),(.225,.373),(.17,.389),(.001,.395)],36)
for x in [-.198,.198]:
    tube('honey',[(x,.30,-.125),(x*1.06,.455,-.193),(x*1.06,.67,-.209),(x*.96,.775,-.215)],.034)
tube('honey',[(.20*cos(a),.72+.115*sin(a),-.212-.02*sin(a)) for a in np.linspace(0,pi,25)],.038)
rounded('oak',(0,.654,-.209),(.393,.119,.056),.026)
for x in [-.14,.14]:oval('brass',(x,.658,-.174),(.014,.014,.009))
save('silla_de_bistro')

# Station cabinets have visible grain, inset drawer fronts and burnished pulls.
rounded('walnut',(0,.24,0),(.97,.455,.93),.027)
for s in [-1,1]:
    rounded('honey',(0,.295,s*.472),(.883,.254,.031),.015)
    rounded('oak',(0,.29,s*.488),(.79,.190,.020),.012)
    for x in [-.10,.10]:oval('brass',(x,.345,s*.510),(.023,.022,.025))
    tube('brass',[(-.105,.346,s*.516),(-.085,.338,s*.537),(.085,.338,s*.537),(.105,.346,s*.516)],.014)
rounded('oak',(0,.452,0),(1.004,.060,1.0),.021)
rounded('honey',(0,.481,0),(1.007,.044,.998),.02)
save('mostrador')

def crate(content):
    rounded('walnut',(0,.18,0),(.98,.32,.94),.021)
    for z in [-.45,.45]:
        for ly in [.209,.334,.435]:
            rounded('oak',(0,ly,z),(.961,.106,.051),.012)
        for x in [-.421,.421]:
            rounded('walnut',(x,.315,z*1.049),(.060,.35,.032),.009)
            for y in [.203,.430]:oval('brass',(x,y,z*1.087),(.011,.011,.010))
    for x in [-.465,.465]:
        rounded('oak',(x,.34,0),(.045,.284,.89),.012)
    rounded('soil',(0,.342,0),(.868,.054,.82),.018)
    places=[(-.25,-.22),(0,-.23),(.24,-.219),(-.235,.02),(.025,.027),(.25,.03),(-.24,.23),(.02,.24),(.25,.23)]
    for i,(x,z) in enumerate(places):
        x+=rng.uniform(-.014,.014);z+=rng.uniform(-.017,.017);y=.421+rng.uniform(-.012,.016)
        if content=='tomate':
            # A loose base layer with two fruits resting on top breaks the rigid grid.
            if i in (7,8):
                x=(-.12 if i==7 else .13)+rng.uniform(-.025,.025);z=.025+rng.uniform(-.035,.035);y=.556+rng.uniform(-.012,.012)
            else:
                x+=rng.uniform(-.035,.035);z+=rng.uniform(-.035,.035);y=.474+rng.uniform(-.012,.012)
            tomato((x,y,z),rng.uniform(.105,.123))
        if content=='pan':
            oval('crust',(x,y,z),(.147,.106,.137),.11)
            oval('loafe',(x,y+.014,z),(.133,.094,.123),.11)
            for j in [-1,0,1]:
                tube('toastmark',[(x+j*.052-.019,y+.095,z-.039),(x+j*.052,y+.108,z),(x+j*.052+.019,y+.096,z+.038)],.006,6)
        if content=='huevo':oval('egg' if i%3 else 'ivory',(x,y,z),(.098,.119,.091),.27*sin(i))
        if content=='aguacate':
            # Lathed taper gives the whole fruit the familiar pear silhouette.
            turned('olive' if i%3==0 else 'pine',(x,.369,z),[(.006,0),(.068,.014),(.097,.055),(.108,.105),(.100,.148),(.075,.190),(.050,.224),(.028,.245),(.018,.264)],20,stretch=(.93,1.02))
            if i==6:
                # One cut half faces the camera; the pale flesh and pit remain readable over the rim.
                oval('apricot',(x,.526,z+.091),(.073,.094,.016),-.08)
                oval('avoflesh',(x,.526,z+.103),(.056,.076,.008),-.08)
                oval('walnut',(x,.522,z+.113),(.031,.038,.016))
        if content=='queso':
            # Triangular footprint makes each piece read as a cheese wedge from above.
            h=.128;w=.218;d=.194;base=.369;top=base+h
            pts=[(x-w/2,base,z+d/2),(x+w/2,base,z+d/2),(x,base,z-d/2),
                 (x-w/2,top,z+d/2),(x+w/2,top,z+d/2),(x,top,z-d/2)]
            faces=[(0,2,1),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)]
            vp=[];vn=[];uv=[];ix=[]
            center=np.mean(np.array(pts),axis=0)
            for face in faces:
                poly=[np.array(pts[k],float) for k in face]
                n=np.cross(poly[1]-poly[0],poly[2]-poly[0]);n/=max(np.linalg.norm(n),1e-9)
                if np.dot(n,np.mean(poly,axis=0)-center)<0:n=-n;poly.reverse()
                start=len(vp)
                for p in poly:vp.append(p);vn.append(n);uv.append((p[0],p[2]))
                for j in range(1,len(poly)-1):ix.extend([start,start+j,start+j+1])
            emit('cheese',vp,vn,uv,ix)
            for dx,dz,r in [(-.046,.025,.019),(.035,.018,.015),(.005,-.034,.018)]:
                oval('toastmark',(x+dx,top+.003,z+dz),(r,.004,r*.78))
        if content=='beicon':
            rounded('pink',(x,y,z),(.26,.053,.136),.018)
            for j in [-1,1]:
                tube('cream',[(x-.118,y+.028,z+j*.032),(x-.04,y+.028,z+j*.027),(x+.034,y+.028,z+j*.036),(x+.118,y+.028,z+j*.023)],.009,6)
    save('caja_'+content)
for food in ('tomate','pan','huevo','aguacate','queso','beicon'):crate(food)

# A terracotta flower box under each striped canopy.
rounded('walnut',(0,.11,0),(1.66,.22,.31),.035)
rounded('oak',(0,.218,0),(1.72,.080,.36),.025)
rounded('soil',(0,.258,0),(1.62,.022,.31),.01)
for i in range(12):
    x=(i-5.5)*.132
    sprigs((x,.23,rng.uniform(-.055,.06)),7,.27)
    for j in range(2):
        z=rng.uniform(-.08,.15);y=rng.uniform(.36,.49);xx=x+rng.uniform(-.058,.058)
        tube('pine',[(x,.239,0),(xx,y,z)],.008)
        flower((xx,y,z),rng.uniform(.045,.067))
save('jardinera')

# Trailing stems and individual leaves frame the outside of the cafe.
for j in range(5):
    x=(j-2)*.12;length=rng.uniform(.62,1.55);z=.02*cos(j)
    points=[(x+.07*sin(i*.95+j),-i*length/10,z+.046*cos(i*.65)) for i in range(11)]
    tube('pine',points,.012)
    for i in range(1,10):
        xx,yy,zz=points[i];a=(1 if i%2 else -1)*(1.38+j*.07)
        leaf((xx,yy,zz),rng.uniform(.20,.32),rng.uniform(.055,.083),a,1.42,rng.choice(['sage','leaf','mint']))
save('hiedra')

