from pathlib import Path
exec(Path('.demo/art-pass/modelar.py').read_text(encoding='utf-8-sig').split('def bread_slice():')[0])
palette.update(enamel='bb4430',highlight='d65638',chrome='beadaa',black='332f30',glass='474946',red='964231',steel='939994',alum='d6d4c9',dial='f4e5c7',bark='6d4937',shrub='5b7835',sunleaf='a4ae4e',terracotta='bc7754')
# Detailed enamel oven: the front door has a separate mesh and follows the original hinge animation.
rounded('iron',(0,.072,0),(.92,.13,.85),.04)
rounded('enamel',(0,.424,0),(.984,.757,.935),.075)
rounded('highlight',(0,.808,0),(.992,.082,.951),.035)
rounded('red',(0,.853,0),(.901,.024,.855),.012)
rounded('enamel',(0,.862,0),(.877,.020,.828),.009)
rounded('gold',(0,.696,.468),(.933,.024,.022),.008)
rounded('black',(0,.377,.466),(.783,.431,.059),.025)
for x in [-.306,.293]:
    oval('brass',(x,.639,.475),(.048,.048,.030))
    oval('dial',(x,.643,.498),(.034,.034,.027))
    tube('iron',[(x,.640,.525),(x-.012,.664,.522)],.005)
oval('brass',(0,.651,.476),(.079,.061,.018))
oval('dial',(0,.652,.490),(.065,.048,.012))
tube('red',[(-.002,.65,.505),(.034,.672,.501)],.004)
for x in [-.37,-.25,-.13,0,.13,.25,.37]:rounded('black',(x,.106,.456),(.07,.023,.01),.005)
save('horno_esmalte')
rounded('enamel',(0,.19,0),(.854,.396,.071),.035)
rounded('brass',(0,.186,.035),(.753,.303,.043),.022)
rounded('black',(0,.186,.060),(.712,.266,.029),.013)
rounded('glass',(0,.178,.071),(.675,.229,.012),.005)
for y in [.105,.142]:
    tube('chrome',[(-.26,y,.083),(.26,y,.083)],.006)
for x in [-.29,.29]:
    tube('brass',[(x,.345,.034),(x,.35,.097)],.022)
tube('walnut',[(-.331,.351,.099),(.331,.351,.099)],.03,14)
save('puerta_horno')
# A single-burner range with a circular iron grate and enamel knobs.
rounded('iron',(0,.215,0),(.945,.39,.91),.042)
rounded('enamel',(0,.361,.00),(.96,.49,.925),.04)
rounded('alum',(0,.567,0),(.993,.080,.971),.027)
rounded('steel',(0,.611,0),(.91,.025,.891),.012)
turned('iron',(0,.628,-.008),[(.001,0),(.315,.0),(.318,.018),(.30,.027),(.27,.024),(.075,.018),(.001,.023)],40)
for i in range(8):
    a=TAU*i/8
    tube('black',[(.158*cos(a),.644,.158*sin(a)),(.22*cos(a),.661,.22*sin(a)),(.36*cos(a),.659,.36*sin(a))],.014)
for x in [-.268,.268]:
    oval('black',(x,.447,.462),(.07,.066,.036));oval('chrome',(x,.451,.489),(.046,.046,.027))
    tube('black',[(x,.46,.515),(x,.475,.511)],.007)
tube('brass',[(-.356,.234,.466),(.356,.234,.466)],.014)
save('fogones')
# Throw clay planters and model the branch structure underneath the canopy.
turned('terracotta',(0,0,0),[(.245,0),(.269,.026),(.275,.063),(.355,.432),(.375,.467),(.39,.47),(.389,.537),(.349,.542),(.332,.484),(.285,.45)],36)
turned('soil',(0,0,0),[(.335,.477),(.001,.479)],32)
for y,r in [(.39,.35),(.50,.39)]:
    pts=[(r*cos(a),y,r*sin(a)) for a in np.linspace(0,TAU,42)]
    tube('honey',pts,.009)
tube('bark',[(0,.47,0),(-.043,.81,-.01),(.015,1.08,.023),(-.072,1.38,0),(0,1.61,.02)],.073,14)
for i in range(10):
    a=i*2.4; reach=.32+.13*(i%3);h=1.42+.26*sin(i*3)
    ex,ez=reach*cos(a),reach*sin(a)
    tube('bark',[(0,.92+.029*i,0),(ex*.65,1.22+.035*i,ez*.58),(ex,h,ez)],.031)
    # Central volume remains in shade underneath a layer of shaped, directional leaves.
    oval('shrub',(ex*.83,h+.07,ez*.85),(.245,.235,.24))
    for j in range(31):
        b=j*2.40+.17*i;hy=(j+.5)/31;rad=sqrt(1-(2*hy-1)**2)
        x,z=ex*.83+.36*rad*cos(b),ez*.85+.34*rad*sin(b)
        leaf((x,h-.22+hy*.57,z),rng.uniform(.18,.32),rng.uniform(.050,.089),b+1.35,rng.uniform(.40,1.50),rng.choice(['leaf','sage','mint','pine']))
    if i%2==0:
        oval('gold',(ex*1.5,h+.02,ez*1.44),(.091,.095,.091))
save('naranjo_del_patio')
# A scalloped bowl of grated cheese beside the plating station.
turned('ceramic',(0,0,0),[(.11,.0),(.13,.017),(.202,.103),(.206,.133),(.193,.146),(.172,.111),(.11,.048),(.002,.035)],36)
for j in range(38):
    a=j*2.4;r=.137*sqrt(j/38);x=r*cos(a);z=r*sin(a);y=.107+.055*(1-r/.137)
    tube('cheese',[(x-.030,y,z-.02),(x,y+.006,z),(x+.036,y,z+.027)],.008,6)
save('cuenco_queso')
