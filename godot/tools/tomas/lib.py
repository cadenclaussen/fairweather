import bpy,sys,os,math,glob
from mathutils import Vector,Matrix,Euler
from bl_ext.user_default.mpfb.services.humanservice import HumanService as HS
from bl_ext.user_default.mpfb.services.targetservice import TargetService as TS
D='/private/tmp/claude-503/s/951096766841/scratchpad/mh';SYS=D+'/data/makehuman_system_assets_cc0'
TD=D+'/blenderhome/extensions/user_default/mpfb/data/targets'
def clean():
    for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
FACE={ # Tomas: about 48, lean, weathered, tired
 'head':{'head-rectangular':.45,'head-fat-decr':.45,'head-age-incr':.35,'head-scale-vert-incr':.12},
 'nose':{'nose-hump-incr':.45,'nose-scale-vert-incr':.3,'nose-point-down':.25,'nose-width2-incr':.25,'nose-volume-incr':.15,'nose-septumangle-decr':.2},
 'eyes':{f'{s}-{k}':v for s in 'lr' for k,v in {'eye-bag-incr':.55,'eye-eyefold-down':.45,'eye-corner1-down':.25,'eye-scale-decr':.12,'eye-height2-decr':.2}.items()},
 'cheek':{f'{s}-{k}':v for s in 'lr' for k,v in {'cheek-bones-incr':.5,'cheek-inner-decr':.4,'cheek-volume-decr':.45}.items()},
 'mouth':{'mouth-scale-horiz-incr':.15,'mouth-upperlip-height-decr':.35,'mouth-lowerlip-height-decr':.2,'mouth-angles-down':.25,'mouth-laugh-lines-in':.5},
 'chin':{'chin-width-incr':.25,'chin-jaw-drop-decr':.1,'chin-prominent-incr':.2,'chin-bones-incr':.3},
 'forehead':{'forehead-temple-decr':.25},'eyebrows':{'eyebrows-trans-down':.35,'eyebrows-trans-forward':.35},'neck':{'neck-scale-horiz-incr':.1}}
def person():
    m=TS.get_default_macro_info_dict();m.update(gender=1.0,age=.66,muscle=.58,weight=.47,proportions=.55,height=.56);m['race']={'asian':.0,'caucasian':1.0,'african':.0}
    b=HS.create_human(macro_detail_dict=m,feet_on_ground=True,scale=.1)
    for d,t in FACE.items():
        for n,v in t.items():
            p=f'{TD}/{d}/{n}.target.gz';assert os.path.exists(p),p;TS.load_target(b,p,weight=v,name=n)
    TS.bake_targets(b);return b
def image(p,col=True):
    i=bpy.data.images.load(p,check_existing=True)
    if not col:i.colorspace_settings.name='Non-Color'
    return i
def cycles(w,h,spp,out,cam,at,fov,ex=0):
    s=bpy.context.scene;s.render.engine='CYCLES';p=bpy.context.preferences.addons['cycles'].preferences;p.compute_device_type='METAL';p.get_devices()
    for d in p.devices:d.use=True
    s.cycles.device='GPU';s.cycles.samples=spp;s.cycles.use_denoising=True;s.render.resolution_x=w;s.render.resolution_y=h;s.view_settings.view_transform='AgX';s.view_settings.exposure=ex
    c=bpy.data.cameras.new('c');o=bpy.data.objects.new('c',c);s.collection.objects.link(o);o.location=cam;o.rotation_euler=(Vector(at)-Vector(cam)).to_track_quat('-Z','Y').to_euler();c.angle=math.radians(fov);s.camera=o;s.render.filepath=out;bpy.ops.render.render(write_still=True)
def lamp(loc,at,e,size,col):
    l=bpy.data.lights.new('l','AREA');l.energy=e;l.size=size;l.color=col;o=bpy.data.objects.new('l',l);bpy.context.scene.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector(at)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
