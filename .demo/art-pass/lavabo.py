from pathlib import Path
exec(Path('.demo/art-pass/modelar.py').read_text(encoding='utf-8-sig').split('def bread_slice():')[0])
palette.update(chrome='b5aca2',brushed='908f86',stone='e3ccb0',water='8eb0a7',ivory='efddbe',clay='d39e76')
# An inset fireclay bowl and curved brass tap, keeping the original water outlet.
rounded('walnut',(0,.23,0),(.958,.448,.946),.028)
rounded('honey',(0,.431,0),(.98,.148,.96),.033)
turned('ceramic',(0,.492,.01),[(.001,.028),(.227,.037),(.323,.092),(.363,.097),(.369,.078),(.337,.003),(.001,.001)][::-1],44,(1.02,.92))
turned('water',(0,.528,.015),[(.001,0),(.218,.014),(.26,.022),(.247,.02)][::-1],36,(1.04,.91))
turned('brushed',(0,.545,.035),[(.001,0),(.047,.002),(.041,.009),(.026,.009),(.001,.010)],24)
for i in range(6):
    a=TAU*i/6
    oval('iron',(.024*cos(a),.557,.035+.024*sin(a)),(.005,.003,.005))
tube('brass',[(0,.515,-.35),(0,.767,-.35),(0,.836,-.33),(0,.857,-.273),(0,.855,-.144),(0,.824,-.097),(0,.76,-.063)],.028,16)
for s in [-1,1]:
    turned('brass',(s*.14,.498,-.34),[(.040,0),(.040,.022),(.023,.040),(.023,.105)],18)
    oval('ceramic',(s*.14,.607,-.34),(.063,.026,.026))
rounded('oak',(0,.25,.475),(.79,.211,.035),.013)
tube('brass',[(-.12,.28,.486),(-.107,.29,.522),(.106,.29,.522),(.12,.28,.486)],.013)
save('fregadero')
# The cookbook remains the recipe interaction on the left counter.
rounded('wine',(0,.531,0),(.418,.043,.348),.016)
rounded('ivory',(0,.566,0),(.397,.038,.327),.011)
rounded('wine',(0,.595,0),(.421,.028,.35),.013)
rounded('brass',(-.15,.610,0),(.013,.006,.33),.003)
for i in range(6):
    a=TAU*i/6;oval('apricot',(.034+.042*cos(a),.612,.041*sin(a)),(.038,.005,.024))
oval('brass',(.034,.613,0),(.022,.006,.02))
rounded('cushion',(.122,.544,.18),(.034,.007,.08),.003)
save('recetario')
# A tapered green bin with an open dark interior and brass handles.
for x in [-.33,.33]:
 for z in [-.32,.32]:
    rounded('iron',(x,.041,z),(.065,.081,.069),.014)
rounded('pine',(0,.26,0),(.81,.44,.78),.039)
rounded('iron',(0,.48,0),(.73,.025,.72),.012)
for x in [-.39,.39]:
    rounded('glaze',(x,.445,0),(.072,.15,.82),.021)
for z in [-.38,.38]:
    rounded('glaze',(0,.445,z),(.82,.15,.070),.021)
for x in [-.415,.415]:
    tube('brass',[(x,.34,-.071),(x*1.06,.345,-.056),(x*1.06,.345,.056),(x,.34,.071)],.015)
save('cubo_verde')
