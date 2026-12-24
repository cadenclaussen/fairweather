import sys;sys.path.insert(0,'/private/tmp/claude-503/s/951096766841/scratchpad/mh')
from lib import *
clean();b=person();b.name='Tomas'
rig=HS.add_builtin_rig(b,'default')
skip=('eyeLook','cheekPuff','jawForward','mouthRoll','tongue','noseSneer','jawLeft','jawRight')
for f in sorted(glob.glob(D+'/data/faceunits01/targets/faceunits/*.target')):
    n=os.path.basename(f)[:-7]
    if not n.startswith(skip):TS.load_target(b,f,weight=0,name=n)
SK=D+'/data/skins02_cc0/skins/jartur69_middleage_slavic_male_with_genitals_and_beard'
HS.set_character_skin(glob.glob(SK+'/*.mhmat')[0],b,skin_type='GAMEENGINE')
def put(p,t,n):
    f=glob.glob(D+'/data/'+p);assert f,p
    o=HS.add_mhclo_asset(f[0],b,asset_type=t,material_type='GAMEENGINE',subdiv_levels=0);o.name=n;return o
put('makehuman_system_assets_cc0/eyes/high-poly/high-poly.mhclo','Eyes','eyes')
put('eyebrows01_cc0/*/mindfront_eyebrows_06/*.mhclo','Eyebrows','brows')
put('makehuman_system_assets_cc0/eyelashes/eyelashes02/*.mhclo','Eyelashes','lashes')
put('suits03_cc-by/clothes/elvs_emt_uniform_jacket_male/*.mhclo','Clothes','jacket')
put('pants01_cc0/clothes/cortu_cargo_pants/*.mhclo','Clothes','pants')
put('shoes03_ccby/clothes/mindfront_shoes_biker_boots_male/*.mhclo','Clothes','boots')
print('BONES',' '.join(x.name for x in rig.data.bones))
for o in bpy.data.objects:
    if o.type=='MESH':print('MESH',o.name,len(o.data.polygons),[m.type for m in o.modifiers],[ (n.image.name,tuple(n.image.size)) for m in o.data.materials if m for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image])
bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='POSE');P=rig.pose.bones
def upd():bpy.context.view_layer.update()
def aim(name,end,d,roll=0):
    """turn a bone so the line from its head to the tail of `end` points along d"""
    upd();p=P[name];h=p.head.copy();cur=(P[end].tail-h).normalized();q=cur.rotation_difference(Vector(d).normalized())
    R=Matrix.Rotation(roll,4,Vector(d).normalized())@q.to_matrix().to_4x4()
    p.matrix=Matrix.Translation(h)@R@Matrix.Translation(-h)@p.matrix;upd()
def turn(name,axis,deg):
    upd();p=P[name];h=p.head.copy();p.matrix=Matrix.Translation(h)@Matrix.Rotation(math.radians(deg),4,Vector(axis))@Matrix.Translation(-h)@p.matrix;upd()
# facing -Y, his left is +X. Leaning forward a little, tired
r=P['root'];hip=P['upperleg01.L'].head.z;r.matrix=Matrix.Translation((0,0,.125-hip))@r.matrix;upd()
turn('root',(1,0,0),-14)
for n,a in(('spine04',9),('spine03',9),('spine02',9),('spine01',8)):turn(n,(1,0,0),a)
turn('neck01',(1,0,0),-5);turn('head',(1,0,0),-15);turn('head',(0,0,1),-10)
aim('upperleg01.L','upperleg02.L',(.26,-1,-.02));aim('lowerleg01.L','lowerleg02.L',(.20,-1,-.05));aim('foot.L','foot.L',(.14,-.35,.93))
upd();hp=P['upperleg01.R'].head.copy();kn=P['lowerleg01.R'].head.copy();an=P['foot.R'].head.copy();a=(kn-hp).length;c_=(an-kn).length;tg=Vector((-.15,hp.y-.60,.135));v=tg-hp;d=v.length;v.normalize();x=(a*a-c_*c_+d*d)/(2*d);hh=math.sqrt(max(a*a-x*x,0));pl=Vector((-.12,-.3,1));pl=(pl-v*pl.dot(v)).normalized();e=hp+v*x+pl*hh
aim('upperleg01.R','upperleg02.R',e-hp);upd();aim('lowerleg01.R','lowerleg02.R',tg-P['lowerleg01.R'].head);fd=(b.parent or rig).data.bones['foot.R'];aim('foot.R','foot.R',Vector((-.12,-1,0)).normalized()*math.hypot(*(fd.tail_local-fd.head_local).xy)+Vector((0,0,(fd.tail_local-fd.head_local).z)))
print('ANKLE',P['foot.R'].head,'TOE',P['foot.R'].tail)
knee=P['lowerleg01.R'].head.copy()
def reach(s,target,pole):
    upd();sh=P['upperarm01.'+s].head.copy();el=P['lowerarm01.'+s].head.copy();wr=P['wrist.'+s].head.copy();a=(el-sh).length;c=(wr-el).length;t=Vector(target);v=t-sh;d=min(v.length,(a+c)*.985);v.normalize()
    x=(a*a-c*c+d*d)/(2*d);h=math.sqrt(max(a*a-x*x,0));pl=Vector(pole);pl=(pl-v*pl.dot(v)).normalized();e=sh+v*x+pl*h
    aim('upperarm01.'+s,'upperarm02.'+s,e-sh);upd();el=P['lowerarm01.'+s].head.copy();aim('lowerarm01.'+s,'lowerarm02.'+s,sh+v*d-el)
reach('R',knee+Vector((.10,.03,.075)),(-1,.2,-.4));aim('wrist.R','wrist.R',(.75,-.45,-.5))
reach('L',knee+Vector((.27,.13,.0)),(1,.3,-.5));aim('wrist.L','wrist.L',(-.92,-.25,.1))
for s in 'LR':
    for f in range(2,6):
        for k in(1,2,3):
            n=f'finger{f}-{k}.{s}'
            if n in P:
                m=P[n].matrix.to_3x3();P[n].matrix=P[n].matrix@Matrix.Rotation(math.radians(16 if s=='R' else 20),4,'X');upd()
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.wm.save_as_mainfile(filepath=D+'/out/stage1.blend')
