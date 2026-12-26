"""Shared by the two stages of Ines (README.md). D is the work folder of tools/tomas."""
import bpy,sys,os,math,glob
from mathutils import Vector,Matrix
from bl_ext.user_default.mpfb.services.humanservice import HumanService as HS
from bl_ext.user_default.mpfb.services.targetservice import TargetService as TS
D=os.environ.get('MAKEHUMAN','mh');SYS=D+'/data/makehuman_system_assets_cc0'
TD=D+'/blenderhome/extensions/user_default/mpfb/data/targets'
SKIN=SYS+'/skins/middleage_caucasian_female'
both=lambda d:{f'{s}-{k}':v for s in 'lr' for k,v in d.items()}
FACE={ # Ines: about 32, proud nose, high cheekbones, outdoors all year
 'head':{'head-diamond':.35,'head-fat-decr':.28,'head-oval':.15},
 'nose':{'nose-scale-vert-incr':.15,'nose-width1-decr':.15,'nose-hump-incr':.30,'nose-volume-decr':.1},
 'eyes':both({'eye-bag-incr':.15,'eye-scale-incr':.10}),
 'cheek':both({'cheek-bones-incr':.50,'cheek-volume-decr':.25}),
 'mouth':{'mouth-lowerlip-height-incr':.15,'mouth-upperlip-height-incr':.12},
 'chin':{'chin-width-decr':.1,'chin-bones-incr':.1},'eyebrows':{'eyebrows-trans-down':.12}}
def clean():
    for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
def person():
    m=TS.get_default_macro_info_dict();m.update(gender=.0,muscle=.54,weight=.45,proportions=.6,height=.56,age=.57);m['race']={'asian':.22,'caucasian':.68,'african':.10}
    b=HS.create_human(macro_detail_dict=m,feet_on_ground=True,scale=.1)
    for d,t in FACE.items():
        for n,v in t.items():
            p=f'{TD}/{d}/{n}.target.gz';assert os.path.exists(p),p;TS.load_target(b,p,weight=v,name=n)
    TS.bake_targets(b);return b
