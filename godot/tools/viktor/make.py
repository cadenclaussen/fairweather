"""Makes Viktor, the missing crewman, out of the way Tomas is made (../tomas): the same steps with another face, an older skin, a long grey
beard full of frost, another hat, and the blue jacket of the station that Ines wears. He stands with his arms out; sit.gd sits him down.
See README.md. Blender --background --python make.py -- 1      (body, face, clothes, bones), then the same with 2 (everything else)"""
import sys,os,re
HERE=os.path.dirname(os.path.abspath(__file__));D=os.environ['MAKEHUMAN']
def read(n):return open(f'{HERE}/../tomas/{n}').read()
def swap(s,*pairs):
    for a,b in pairs:
        assert a in s,'not found in the files of Tomas: '+a[:70];s=s.replace(a,b)
    return s
FACE="""FACE={ # Viktor: about 63, broad, heavy brow, a big straight nose
 'head':{'head-square':.35,'head-fat-incr':.18,'head-age-incr':.75,'head-scale-horiz-incr':.15},
 'nose':{'nose-scale-horiz-incr':.45,'nose-volume-incr':.45,'nose-width2-incr':.55,'nose-point-width-incr':.4,'nose-scale-vert-incr':.1},
 'eyes':{f'{s}-{k}':v for s in 'lr' for k,v in {'eye-bag-incr':.7,'eye-eyefold-down':.6,'eye-scale-decr':.15}.items()},
 'cheek':{f'{s}-{k}':v for s in 'lr' for k,v in {'cheek-bones-incr':.25,'cheek-volume-incr':.15,'cheek-inner-decr':.35}.items()},
 'mouth':{'mouth-scale-horiz-incr':.2,'mouth-upperlip-height-decr':.4,'mouth-lowerlip-height-decr':.3,'mouth-laugh-lines-in':.6},
 'chin':{'chin-width-incr':.45},
 'eyebrows':{'eyebrows-trans-down':.45,'eyebrows-trans-forward':.45},'neck':{'neck-scale-horiz-incr':.2}}
"""
lib=swap(read('lib.py'),("D='/private/tmp/claude-503/s/951096766841/scratchpad/mh'",f"D={D!r}"),('gender=1.0,age=.66,muscle=.58,weight=.47,proportions=.55,height=.56','gender=1.0,age=.84,muscle=.52,weight=.58,proportions=.5,height=.58'))
lib=re.sub(r"FACE=\{ # Tomas.*?\n(?=def person)",lambda _:FACE,lib,flags=re.S)
TOP=re.compile(r"^import sys;sys\.path\.insert\(0,'[^']*'\)\nfrom lib import \*\n")
OLD="jartur69_old_slavic_male_with_genitals_and_beard"
import glob
SKIN=[p for p in glob.glob(f'{D}/data/skins02_cc0/skins/{OLD}/*.png') if 'dif' in p.lower() or 'diff' in p.lower()]
stage=sys.argv[-1] if sys.argv[-1] in '12' else '1'
s=read(f'stage{stage}.py');assert TOP.search(s);s=lib+TOP.sub('',s)
if stage=='1':
    s=swap(s,("b.name='Tomas'","b.name='Viktor'"),('jartur69_middleage_slavic_male_with_genitals_and_beard',OLD),('/out/stage1.blend','/out/viktor1.blend'))
    a=s.index("bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='POSE')");s=s[:a]+"bpy.ops.wm.save_as_mainfile(filepath=D+'/out/viktor1.blend')\n"
else:
    skin=sorted(SKIN,key=lambda p:('light' not in p.lower(),p))[0]
    s=swap(s,("OUT='/Users/cadclau30/src/fairweather/godot/assets/characters/tomas'",f"OUT={os.path.normpath(HERE+'/../../assets/characters/viktor')!r}"),('/out/stage1.blend','/out/viktor1.blend'),('/out/stage2.blend','/out/viktor2.blend'),("O['Tomas']","O['Viktor']"),("'/tomas.glb'","'/viktor.glb'"),
      ("D+'/data/skins02_cc0/skins/jartur69_middleage_slavic_male_with_genitals_and_beard/Jartur_mid_old_Slavic_Male_with_Genitals_and_Beard_lsdif_lighter.png'",repr(skin)),
      (",('skins02_cc0/skins/jartur69_middleage_slavic_male_with_genitals_and_beard/Jartur_mid_old_Slavic_Male_with_Genitals_and_Beard_lsdif_lighter.png','hands_color.png')",""),
      # the cold has taken the blood out of his face, and hoarfrost lies on it
      ("C=C*np.array([1.0,.955,.92])*.93","g_=C.mean(-1,keepdims=True);C=C*.66+g_*.34*np.array([.96,1.0,1.05]);C=C*np.array([.95,.98,1.02])*.93;lp_=lps[...,None];C=C*(1-lp_*.45)+np.array([.34,.32,.36])*lp_*.45;hf=np.clip(S(.42,.70,fbm(P,52,4,91))*(.35+.65*S(.55,.85,vn(P,900,92)))*(.35+.65*S(-.1,.5,N[...,2])),0,1)[...,None]*.24;C=C*(1-hf)+np.array([.80,.84,.90])*hf"),
      # a long beard, nearly white, thick with frost where his breath froze
      ("grey=random.random()<(.42 if x<.03 and p.z<mz-.02 else .16);base=(.30,.27,.235) if grey else random.choice([(.085,.055,.036),(.115,.072,.045),(.062,.042,.030)])","icy=random.random()<(.55 if x<.032 and p.z<mz+.012 else .16);base=(.86,.89,.93) if icy else random.choice([(.44,.42,.39),(.36,.34,.32),(.52,.50,.47),(.25,.235,.22)])"),
      ("l=random.uniform(.008,.013);lift=.30","l=random.uniform(.013,.020);lift=.34"),
      ("l=random.uniform(.010,.017)*(1.18 if p.z<mz-.025 else 1);lift=.42","l=random.uniform(.020,.032)*(1.55 if p.z<mz-.020 else 1)*(1.25 if x<.028 else 1);lift=.34"),
      ("(.075*k,.05*k,.034*k),.16,.05)","(.40*k,.385*k,.36*k),.16,.05)"))
    # no fleece and no splint
    a=s.index("jc=np.array([.155,.168,.118])");b=s.index("# ---------- skin everything to the skeleton")
    ines=open(f'{HERE}/../ines/stage2.py').read();q=ines.index("jm=O['jacket'].data;ju=");w=ines.index("# ---------- the collar stood wide open")
    s=s[:a].rstrip().rsplit('\n',1)
    s=s[0]+'\n'+s[1].split('sh=np.clip(r')[0].rstrip(';')+'\n'+ines[q:w].replace("log('jacket')","log('jacket')")+'\nct=[];ob=[]\n'+(lambda f:f[f.index("# ---------- skin everything"):])(swap(read('stage2.py'),('/out/stage2.blend','/out/viktor2.blend'),("OUT+'/tomas.glb'","OUT+'/viktor.glb'"),(",('skins02_cc0/skins/jartur69_middleage_slavic_male_with_genitals_and_beard/Jartur_mid_old_Slavic_Male_with_Genitals_and_Beard_lsdif_lighter.png','hands_color.png')","")))
exec(compile(s,f'viktor{stage}','exec'),{'__name__':'__main__','__file__':__file__})
