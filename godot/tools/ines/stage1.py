import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from lib import *
clean();b=person();b.name='Ines'
rig=HS.add_builtin_rig(b,'default')
skip=('eyeLook','cheekPuff','jawForward','mouthRoll','tongue','noseSneer','jawLeft','jawRight')
for f in sorted(glob.glob(D+'/data/faceunits01/targets/faceunits/*.target')):
    n=os.path.basename(f)[:-7]
    if not n.startswith(skip):TS.load_target(b,f,weight=0,name=n)
HS.set_character_skin(glob.glob(SKIN+'/*.mhmat')[0],b,skin_type='GAMEENGINE')
def put(p,t,n):
    f=glob.glob(D+'/data/'+p);assert f,p
    o=HS.add_mhclo_asset(f[0],b,asset_type=t,material_type='GAMEENGINE',subdiv_levels=0);o.name=n;return o
put('makehuman_system_assets_cc0/eyes/high-poly/high-poly.mhclo','Eyes','eyes')
put('eyebrows01_cc0/*/mindfront_eyebrows_08/*.mhclo','Eyebrows','brows')
put('makehuman_system_assets_cc0/eyelashes/eyelashes02/*.mhclo','Eyelashes','lashes')
put('suits03_cc-by/clothes/elvs_emt_uniform_jacket_female/*.mhclo','Clothes','jacket')
put('shirts02_ccby/clothes/mindfront_knitted_sweater_01/*.mhclo','Clothes','sweater')
put('pants01_cc0/clothes/cortu_cargo_pants/*.mhclo','Clothes','pants')
put('shoes03_ccby/clothes/mindfront_shoes_biker_boots_female/*.mhclo','Clothes','boots')
for o in bpy.data.objects:
    if o.type=='MESH':
        z=[v.co.z for v in o.data.vertices];print('MESH',o.name,len(o.data.polygons),round(min(z),3),round(max(z),3),[(n.image.name,tuple(n.image.size)) for m in o.data.materials if m for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image])
bpy.ops.wm.save_as_mainfile(filepath=D+'/out/ines1.blend')
