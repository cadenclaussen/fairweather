import sys;sys.path.insert(0,'/private/tmp/claude-503/s/951096766841/scratchpad/mh')
from lib import *
import numpy as np,bmesh,random,time
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
T0=time.time();log=lambda *a:print('LOG',round(time.time()-T0,1),*a,flush=True)
OUT='/Users/cadclau30/src/fairweather/godot/assets/characters/tomas';os.makedirs(OUT,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=D+'/out/stage1.blend')
O=bpy.data.objects;b=O['Tomas'];rig=next(o for o in O if o.type=='ARMATURE');rig.data.pose_position='REST';bpy.context.view_layer.update()
random.seed(4);np.random.seed(4)
B={x.name:x for x in rig.data.bones}
eyeC={s:B['eye.'+s].head_local.copy() for s in 'LR'};mouth=(B['oris05'].head_local+B['oris01'].head_local)/2 if 'oris05' in B else None
for m in list(b.modifiers):
    if m.type!='ARMATURE':b.modifiers.remove(m)
# ---------- keep only what shows: head and neck, hands
gi={g.index:g.name for g in b.vertex_groups}
def main(v):
    w=[(g.weight,gi[g.group]) for g in v.groups if gi[g.group] in B];return max(w)[1] if w else ''
HEAD=('head','neck','jaw','special','oris','levator','orbicularis','temporalis','oculi','risorius','tongue','eye');ZN=B['neck01'].head_local.z-.05
kind=[0]*len(b.data.vertices)
for v in b.data.vertices:
    if v.index>=13380:continue
    n=main(v)
    if n.startswith(HEAD) or(v.co.z>ZN and abs(v.co.x)<.11):kind[v.index]=1
    elif n.startswith(('wrist','finger','metacarpal','lowerarm02')):kind[v.index]=2
def part(name,k,keys):
    o=b.copy();o.data=b.data.copy();o.name=name;bpy.context.scene.collection.objects.link(o)
    if not keys:o.shape_key_clear()
    m=bmesh.new();m.from_mesh(o.data);m.verts.ensure_lookup_table();bmesh.ops.delete(m,geom=[v for v in m.verts if kind[v.index]!=k],context='VERTS');m.to_mesh(o.data);m.free();return o
def smooth_up(o,lv=1):
    """subdivide and keep the shape keys"""
    ks=[(k.name,np.array([c for p in k.data for c in p.co],dtype=np.float32)) for k in o.data.shape_keys.key_blocks] if o.data.shape_keys else []
    t=o.copy();t.data=o.data.copy()
    if ks:t.shape_key_clear()
    t.modifiers.clear();bpy.context.scene.collection.objects.link(t);t.modifiers.new('s','SUBSURF').levels=lv
    def ev(c=None):
        if c is not None:t.data.vertices.foreach_set('co',c);t.data.update()
        bpy.context.view_layer.update();return bpy.data.meshes.new_from_object(t.evaluated_get(bpy.context.evaluated_depsgraph_get()),preserve_all_data_layers=True,depsgraph=bpy.context.evaluated_depsgraph_get())
    new=ev(ks[0][1] if ks else None);nm=o.name;old=o.data
    if o.data.shape_keys:o.shape_key_clear()
    o.data=new
    if ks:
        o.shape_key_add(name='Basis')
        for n,c in ks[1:]:
            e=ev(c);a=np.empty(len(e.vertices)*3,dtype=np.float32);e.vertices.foreach_get('co',a);k=o.shape_key_add(name=n);k.data.foreach_set('co',a);bpy.data.meshes.remove(e)
    O.remove(t);o.data.shade_smooth()
head=part('head',1,True);hands=part('hands',2,False);smooth_up(head);smooth_up(hands);O.remove(b)
smooth_up(O['pants'],2);smooth_up(O['jacket'],0) if False else None
for n in('jacket','boots','eyes','brows'):O[n].data.shade_smooth()
log('meshes',{o.name:len(o.data.polygons) for o in O if o.type=='MESH'},'keys',len(head.data.shape_keys.key_blocks))
# ---------- landmarks
co=np.empty(len(head.data.vertices)*3,dtype=np.float32);head.data.vertices.foreach_get('co',co);co=co.reshape(-1,3);nr=np.empty(len(co)*3,dtype=np.float32);head.data.vertices.foreach_get('normal',nr);nr=nr.reshape(-1,3)
L=eyeC['L'];ez=L.z;ex=L.x;front=co[(np.abs(co[:,0])<.012)&(co[:,2]>ez-.09)&(co[:,2]<ez)];tip=front[front[:,1].argmin()]
lip=front[(front[:,2]<tip[2]-.018)&(front[:,2]>tip[2]-.055)];mz=float(mouth.z) if mouth else float(tip[2]-.038);top=co[:,2].max();chin=co[(np.abs(co[:,0])<.01)&(co[:,1]<tip[1]+.05)][:,2]
chz=ez-.118;log('eye',tuple(L),'tip',tip,'mouth',mz,'top',top)
yF0=float(tip[1]);ear0=float(np.mean([c[1] for c in co if abs(c[0])>.078 and abs(c[2]-ez)<.03]))
# ---------- numpy noise
def rnd(i,j,k,s=0):
    n=(i*374761393+j*668265263+k*2147483647+s*1274126177).astype(np.int64)&0xffffffff;n=((n^(n>>13))*1274126177)&0xffffffff;return ((n^(n>>16))&0xffffff)/16777215.
def vn(P,f,s=0):
    q=P*f;i=np.floor(q).astype(np.int64);t=q-i;t=t*t*(3-2*t);r=0
    for a in(0,1):
        for c in(0,1):
            for d in(0,1):r=r+rnd(i[...,0]+a,i[...,1]+c,i[...,2]+d,s)*(t[...,0] if a else 1-t[...,0])*(t[...,1] if c else 1-t[...,1])*(t[...,2] if d else 1-t[...,2])
    return r.astype(np.float32)
def fbm(P,f,o=4,s=0):return sum(vn(P,f*2**k,s+k)*.5**(k+1) for k in range(o))
def cell(P,f,s=0):
    q=P*f;i=np.floor(q).astype(np.int64);best=np.full(q.shape[:-1],9.,np.float32)
    for a in(-1,0,1):
        for c in(-1,0,1):
            for d in(-1,0,1):
                A=i+np.array([a,c,d]);o=np.stack([rnd(A[...,0],A[...,1],A[...,2],s+w) for w in(0,1,2)],-1);best=np.minimum(best,((A+o-q)**2).sum(-1))
    return np.sqrt(best)
S=lambda a,c,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(c-a),0,1))
def save(n,a,col):
    h,w=a.shape[:2];i=bpy.data.images.new(n,w,h,alpha=a.shape[2]==4);px=np.ones((h,w,4),np.float32);px[...,:a.shape[2]]=np.clip(a,0,1);i.pixels.foreach_set(px.ravel());i.filepath_raw=f'{OUT}/{n}';i.file_format='PNG';i.save();bpy.data.images.remove(i)
def load(p):
    i=bpy.data.images.load(p);w,h=i.size;a=np.empty(w*h*4,np.float32);i.pixels.foreach_get(a);return a.reshape(h,w,4)
def nrm(h,mx,my,k=1):
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))/(2*mx);gy=(np.roll(h,-1,0)-np.roll(h,1,0))/(2*my);n=np.stack([-gx*k,-gy*k,np.ones_like(h)],-1);return n/np.linalg.norm(n,axis=-1,keepdims=True)*.5+.5
# ---------- the head gets its own picture, cropped from the body's skin picture
R=3072;me=head.data;uv=np.empty(len(me.loops)*2,np.float32);me.uv_layers.active.data.foreach_get('uv',uv);uv=uv.reshape(-1,2);lv=np.empty(len(me.loops),np.int32);me.loops.foreach_get('vertex_index',lv)
# only the face and neck islands matter: leave out stray islands such as the inside of the mouth
lo,hi=uv.min(0),uv.max(0);log('uv box',lo,hi);span=(hi-lo).max()*1.01
nu=(uv-lo)/span;me.uv_layers.active.data.foreach_set('uv',nu.ravel())
if not(os.path.exists(OUT+'/head_color.png') and '--skin' not in sys.argv):
    P=np.zeros((R,R,3),np.float32);M=np.zeros((R,R),bool);N=np.zeros((R,R,3),np.float32);me.calc_loop_triangles();px=nu*R-.5
    for t in me.loop_triangles:
        q=px[list(t.loops)];vi=list(t.vertices);x0,y0=np.floor(q.min(0)).astype(int)-1;x1,y1=np.ceil(q.max(0)).astype(int)+2;x0=max(x0,0);y0=max(y0,0);x1=min(x1,R);y1=min(y1,R)
        if x1<=x0 or y1<=y0:continue
        d=(q[1,0]-q[0,0])*(q[2,1]-q[0,1])-(q[2,0]-q[0,0])*(q[1,1]-q[0,1])
        if abs(d)<1e-9:continue
        X,Y=np.meshgrid(np.arange(x0,x1),np.arange(y0,y1));u=((X-q[0,0])*(q[2,1]-q[0,1])-(q[2,0]-q[0,0])*(Y-q[0,1]))/d;v=((q[1,0]-q[0,0])*(Y-q[0,1])-(X-q[0,0])*(q[1,1]-q[0,1]))/d
        e=.06;k=(u>-e)&(v>-e)&(u+v<1+e);w=np.stack([1-u-v,u,v],-1)[k];ys,xs=Y[k],X[k];P[ys,xs]=w@co[vi];N[ys,xs]=w@nr[vi];M[ys,xs]=True
    log('raster',M.mean())
    src=load(D+'/data/skins02_cc0/skins/jartur69_middleage_slavic_male_with_genitals_and_beard/Jartur_mid_old_Slavic_Male_with_Genitals_and_Beard_lsdif_lighter.png')[...,:3];H0,W0=src.shape[:2]
    g=(np.arange(R)+.5)/R*span;U,Vv=np.meshgrid(g+lo[0],g+lo[1]);fx=np.clip(U*W0-.5,0,W0-1.01);fy=np.clip(Vv*H0-.5,0,H0-1.01);ix=fx.astype(int);iy=fy.astype(int);tx=(fx-ix)[...,None];ty=(fy-iy)[...,None]
    C=((src[iy,ix]*(1-tx)+src[iy,ix+1]*tx)*(1-ty)+(src[iy+1,ix]*(1-tx)+src[iy+1,ix+1]*tx)*ty).astype(np.float32);del U,Vv,fx,fy,ix,iy,tx,ty
    ax=np.abs(P[...,0]);y=P[...,1];z=P[...,2];ff=S(.02,-.45,N[...,1])                      # 1 where the skin faces forward
    dx=np.linalg.norm(np.roll(P,-1,1)-np.roll(P,1,1),axis=-1)/2;dy=np.linalg.norm(np.roll(P,-1,0)-np.roll(P,1,0),axis=-1)/2;mx=np.clip(dx,2e-5,4e-4);my=np.clip(dy,2e-5,4e-4);log('mm per pixel',np.median(dx[M])*1000)
    warp=(fbm(P,28,3,9)-.45)
    # pores, fine creases, then the lines of a face that has been outdoors for thirty years
    pore=cell(P,820,1);pores=-np.clip(.42-pore,0,1)*2.2e-4*(.45+.9*S(.05,.0,np.abs(ax-.022)+np.abs(z-tip[2]-.005)*.6));fine=-(1-np.abs(fbm(P,420,2,5)*2-1.0).clip(0,1))**4*7e-5
    fh=S(ez+.030,ez+.042,z)*S(ez+.098,ez+.078,z)*S(.062,.030,ax)*ff;lz=(z-ez-.036+warp*.013+ax*ax*1.4)/.0135;fore=-np.exp(-((lz-np.round(lz))/.10)**2)*5.5e-4*fh*(.35+1.1*vn(P,60,3))
    fro=-np.exp(-((ax-.0085-warp*.006)/.0011)**2)*S(ez+.004,ez+.012,z)*S(ez+.036,ez+.024,z)*6e-4*ff
    ang=np.arctan2(z-ez+.002,ax-ex-.016);rad=np.hypot(z-ez+.002,ax-ex-.016);ca=(ang+warp*.7)/.34;crow=-np.exp(-((ca-np.round(ca))/.13)**2)*4.8e-4*S(.0035,.010,rad)*S(.036,.018,rad)*S(1.0,.75,np.abs(ang))
    bag=(ez-z-.013-(ax-ex)**2*-7+warp*.004);und=-(np.exp(-(bag/.0011)**2)+.7*np.exp(-((bag-.006)/.0011)**2))*3.6e-4*S(.021,.012,np.abs(ax-ex))*ff
    nl=ax-(.0205+(tip[2]+.006-z)*.47+warp*.004);naso=-np.exp(-(nl/.0019)**2)*7.5e-4*S(tip[2]+.012,tip[2]+.002,z)*S(mz-.014,mz+.004,z)*ff
    lps=S(.0085,.006,np.abs(z-mz))*S(.028,.024,ax)*S(tip[1]+.030,tip[1]+.022,y);lc=ax/.0021+warp*3;crack=-np.exp(-((lc-np.round(lc))/.16)**2)*2.6e-4*lps
    nk=S(chz-.012,chz-.03,z)*ff;nz=(z+warp*.02)/.021;neck=-np.exp(-((nz-np.round(nz))/.07)**2)*4e-4*nk
    h=pores*(1-lps*.8)+fine+fore+fro+crow+und+naso+crack+neck+(fbm(P,230,2,7)-.4)*2.2e-4;h[~M]=0
    save('head_normal.png',nrm(h,mx,my,1.0),False);log('normal map')
    line=np.clip(-(fore+fro+crow+und+naso+crack+neck)/6e-4,0,1)[...,None]
    lum=C.mean(-1,keepdims=True);C=C*(1-line*.22);C*=(.90+.20*fbm(P,95,4,21))[...,None];C*=(1-np.clip(.34-pore,0,1)*.32)[...,None]
    red=np.maximum(np.maximum(S(.021,.004,np.sqrt(ax**2+(z-tip[2]-.004)**2+(y-tip[1]-.006)**2)),S(.036,.010,np.sqrt(((ax-.045)*1.0)**2+(z-ez+.040)**2))*.8*ff),S(.066,.075,ax)*S(ez-.05,ez-.02,z)*S(ez+.045,ez+.02,z)*.8);red=red*(.55+.7*fbm(P,70,3,31));C=C*(1-red[...,None]*np.array([.02,.22,.20]))
    eyeS=S(.020,.010,np.hypot((ax-ex)*.8,z-ez+.010))*ff;C=C*(1-eyeS[...,None]*np.array([.20,.27,.20]))
    vein=(np.abs(fbm(P,190,3,41)*2-.95)<.03)*red*.10;C=C*(1-vein[...,None]*np.array([.1,1,1]))
    spot=np.clip(.20-cell(P,75,51),0,1)*S(.45,.8,vn(P,40,52))*1.6;C=C*(1-spot[...,None]*np.array([.35,.5,.6]))
    bl=S(0,.012,mz+.004+np.maximum(0,ax-.030)*.62+np.maximum(0,y-(ear0-.040))*1.5-z)*S(chz-.03,chz-.008,z)*S(ear0+.004,ear0-.012,y)*(1-lps);ms=S(mz+.005,mz+.009,z)*S(tip[2]-.003,tip[2]-.008,z)*S(.032,.024,ax)*S(yF0+.04,yF0+.03,y)
    bm=np.clip(bl+ms,0,1)[...,None]*(.45+.25*fbm(P,260,2,71))[...,None];C=C*(1-bm)+np.array([.21,.155,.12])*bm
    C=C*np.array([1.0,.955,.92])*.93
    # spread the colours past the edges so no seam shows
    for _ in range(10):
        mm=M
        for a,s_ in((0,1),(0,-1),(1,1),(1,-1)):
            r=np.roll(mm,s_,a)&~M;C[r]=np.roll(C,s_,a)[r];M=M|r
    save('head_color.png',C,True)
    ro=.56-.13*S(.03,.0,ax)*ff*S(ez-.05,ez,z)-.10*red+.10*fbm(P,160,2,61)-lps*.12+S(.0,.4,.42-pore)*.1;save('head_rough.png',np.repeat(ro[...,None],3,-1),False);log('skin done');del P,N,C,h

# ---------- hair cards: beard, moustache, hair below the hat, fleece on the collar
W=512;strip=np.zeros((W,W,4),np.float32);strip[...,:3]=.55;rows=np.arange(W)/W
for c in range(4):
    for s in range(10):
        x0=(c+.5+random.uniform(-.36,.36))*W/4;x1=x0+random.uniform(-16,16);ln=random.uniform(.62,1.0);br=random.uniform(.55,1.0);wd=random.uniform(1.7,3.0);bend=random.uniform(-9,9)
        for r in range(int(W*ln)):
            t=r/(W*ln);xc=x0+(x1-x0)*t+bend*math.sin(t*3.1);wi=wd*(1-t**2.5)+.3
            for xx in range(int(xc-wi-1),int(xc+wi+2)):
                if c*W/4<=xx<(c+1)*W/4:
                    a=max(0,min(1,wi-abs(xx-xc)+.5))
                    if a>strip[r,xx,3]*.6:strip[r,xx,:3]=br*(.8+.2*t)
                    strip[r,xx,3]=max(strip[r,xx,3],a)
save('hair.png',strip,True)
class Cards:
    def __init__(s):s.v=[];s.f=[];s.u=[];s.c=[];s.n=[];s.src=[]
    def add(s,p,n,d,l,w,col,lift=.35,curl=0,seg=3):
        n=n.normalized();d=(d-n*d.dot(n)).normalized();sd=n.cross(d).normalized();b0=len(s.v);c=random.randrange(4)
        for i in range(seg+1):
            t=i/seg;q=p-n*.0007+d*(l*t)+n*(l*(lift*t-curl*t*t))
            for k in(0,1):s.v.append(q+sd*(w*(k-.5)*(1-.25*t)));s.u.append(((c+.03+k*.94)/4,t*.99+.005));s.c.append(col);s.n.append((n+d*.15).normalized());s.src.append(p)
        for i in range(seg):a=b0+2*i;s.f.append((a,a+1,a+3,a+2))
    def make(s,name):
        m=bpy.data.meshes.new(name);m.from_pydata([tuple(v) for v in s.v],[],s.f);u=m.uv_layers.new(name='UVMap');ca=m.color_attributes.new('Color','FLOAT_COLOR','POINT')
        for l in m.loops:u.data[l.index].uv=s.u[l.vertex_index]
        for i,c in enumerate(s.c):ca.data[i].color=(*c,1)
        m.shade_smooth();m.normals_split_custom_set_from_vertices([tuple(n) for n in s.n]);o=O.new(name,m);bpy.context.scene.collection.objects.link(o);return o
me.calc_loop_triangles();tri=[(tuple(t.vertices),t.area) for t in me.loop_triangles if me.vertices[t.vertices[0]].co.z<ez+.06];cum=np.cumsum([a for _,a in tri]);V3=[v.co.copy() for v in me.vertices];N3=[v.normal.copy() for v in me.vertices]
def pick():
    t=tri[int(np.searchsorted(cum,random.random()*cum[-1]))][0];a,c=random.random(),random.random()
    if a+c>1:a,c=1-a,1-c
    w=(1-a-c,a,c);return sum((V3[t[i]]*w[i] for i in range(3)),Vector()),sum((N3[t[i]]*w[i] for i in range(3)),Vector()).normalized()
yF=float(tip[1]);yE=max(c[1] for c in co if abs(c[0])>.07 and abs(c[2]-ez)<.03);beard=Cards();n=0;tries=0;ss=lambda a,c,x:float(S(a,c,x))
ear=float(np.mean([c[1] for c in co if abs(c[0])>.078 and abs(c[2]-ez)<.03]));log('ear y',ear,'nose y',yF)
while n<9500 and tries<300000:
    tries+=1;p,q=pick();x=abs(p.x);dm=p.z-mz
    if p.y>ear-.012 and p.z>mz-.004 or p.y>ear+.004 or p.z<chz-.028 or q.length<.5:continue
    if p.y>yF+.030 and x<.024 and abs(dm)<.012:continue      # inside the mouth
    must=dm>.0065 and dm<tip[2]-mz-.004 and x<.030-(dm-.0065)*.35 and p.y<yF+.036
    lipz=abs(dm)<.0075 and x<.0265
    line_=mz+.004+max(0,(x-.030))*.62+max(0,(p.y-(ear-.040)))*1.5          # upper edge, rising to the sideburn
    side=x>.060 and p.y>ear-.034 and p.y<ear-.013 and p.z<ez+.055
    low=p.z<line_ and not lipz and not(x<.030 and dm>-.002)
    if not(must or low or side):continue
    dens=1.0
    if low and not side:dens*=ss(0,.010,line_-p.z)*.92+.08
    if low and x<.010 and dm>-.018:dens*=.75
    dens*=ss(chz-.028,chz-.008,p.z)
    if random.random()>dens:continue
    sx=1 if p.x>0 else -1;grey=random.random()<(.42 if x<.03 and p.z<mz-.02 else .16);base=(.30,.27,.235) if grey else random.choice([(.085,.055,.036),(.115,.072,.045),(.062,.042,.030)])
    k=random.uniform(.8,1.2);col=tuple(v*k for v in base)
    if must:d=Vector((sx*.75,-.05,-.75));l=random.uniform(.008,.013);lift=.30
    elif side and p.z>mz+.03:d=Vector((0,.15,-1));l=random.uniform(.007,.012);lift=.22
    else:d=Vector((-sx*.12,-.28,-1));l=random.uniform(.010,.017)*(1.18 if p.z<mz-.025 else 1);lift=.42
    d+=Vector((random.gauss(0,.22),random.gauss(0,.2),random.gauss(0,.18)));beard.add(p,q,d,l,random.uniform(.0028,.0044),col,lift*.8,.16);n+=1
nh=0;tries=0
while nh<2300 and tries<200000:
    tries+=1;p,q=pick()
    temple=p.z>ez+.020 and abs(p.x)>.058 and p.y>yF+.088
    if not temple and (p.y<ear+.024 or p.z<ez-.055 or q.y<-.2):continue
    k=random.uniform(.7,1.2);beard.add(p,q,Vector((random.gauss(0,.2),.25,-1)),random.uniform(.012,.022),random.uniform(.004,.006),(.075*k,.05*k,.034*k),.16,.05);nh+=1
hairO=beard.make('beard');log('cards',n,nh)
# ---------- knitted hat, wrapped round the real shape of the head
bv=BVHTree.FromPolygons([tuple(v) for v in V3],[tuple(p.vertices) for p in me.polygons]);A_=120;Cn=Vector((0,(yF+.012+co[:,1].max())/2+.004,ez+.053))
tilt=lambda a:.013*-math.cos(a)                    # rim: higher over the brow, lower at the nape
def radius(a,e):
    d=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)));hit=bv.ray_cast(Cn+d*.3,-d);return (hit[0]-Cn).length if hit[0] else .09
def shell(rows,off,name):
    G=np.array([[radius(j/A_*2*math.pi,max(r[0],-.12)) for j in range(A_)] for r in rows]);
    for _ in range(6):G=np.maximum(G,(np.roll(G,1,1)+np.roll(G,-1,1)+np.roll(G,2,1)+np.roll(G,-2,1))/4)
    vs=[];fs=[];us=[]
    for i,(e,o,vv) in enumerate(rows):
        for j in range(A_+1):
            a=j/A_*2*math.pi;d=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)));w=.0022*math.sin(a*3+e*4)+.0016*math.sin(a*7-e*9);vs.append(Cn+d*(G[i][j%A_]+o+off+w)+Vector((0,0,-tilt(a)*-1*math.cos(e))));us.append((j/A_*13,vv))
    for i in range(len(rows)-1):
        for j in range(A_):q=i*(A_+1)+j;fs.append((q,q+1,q+A_+2,q+A_+1))
    m=bpy.data.meshes.new(name);m.from_pydata([tuple(v) for v in vs],[],fs);u=m.uv_layers.new(name='UVMap')
    for l in m.loops:u.data[l.index].uv=us[l.vertex_index]
    m.shade_smooth();o=O.new(name,m);bpy.context.scene.collection.objects.link(o);return o
dg=math.radians;crown=shell([(dg(5+85*i/26),.006+.016*S(.35,1,i/26)-.012*S(.93,1,i/26),i/26*4.6) for i in range(27)],0,'hat_crown')
cf=[(dg(-5),.001,0)]+[(dg(-6+t*33),.0115+.0035*math.sin(t*math.pi),t*1.6+.05) for t in [k/9 for k in range(10)]]+[(dg(28),.004,1.75)];cuff=shell(cf,0,'hat_cuff')
Rk=512;yy,xx=np.mgrid[0:Rk,0:Rk]/Rk;rb=np.abs(np.sin(xx*math.pi*6));sg=xx*12%1-.5;st=np.abs(np.sin((yy*20+np.abs((xx*12%1)-.5)*1.1)*math.pi));kh=rb**.6*.0016+st**.7*.0005;save('knit_normal.png',nrm(kh,.045/Rk*1.0,.035/Rk,1.0),False);save('knit_color.png',np.repeat((.38+.62*rb**.7*(.6+.4*st))[...,None],3,-1),True)
log('hat')
rim=lambda v:Cn.z+.013*math.cos(math.atan2(v.x,-(v.y-Cn.y)))+.012   # skin well under the hat is not needed
mm_=bmesh.new();mm_.from_mesh(me);bmesh.ops.delete(mm_,geom=[v for v in mm_.verts if v.co.z>rim(v.co)+.006],context='VERTS')
# ---------- jacket: the badge and stripes vanish in the red channel, which leaves only the folds and seams
J=load(D+'/data/suits03_cc-by/clothes/elvs_emt_uniform_jacket_male/rescueteam_jacket.png')[...,:3];sat=J.max(-1)-J.min(-1);r=J[...,0];grey=(sat<.10)&(r>.25)&(r<.72);jj,ii=np.mgrid[0:J.shape[0],0:J.shape[1]];Q=np.stack([ii/J.shape[1],jj/J.shape[0],np.zeros_like(r)],-1).astype(np.float32)
sh=np.clip(r,.25,1);f1=fbm(Q,9,5,3);f2=fbm(Q,60,3,8);jc=np.array([.155,.168,.118])*(sh**1.3)[...,None]*(.72+.55*f1+.25*f2)[...,None];dirt=S(.52,.72,fbm(Q,14,5,77))[...,None];jc=jc*(1-dirt*.45)+np.array([.10,.075,.05])*dirt*.32;jc=np.where(grey[...,None],np.array([.40,.32,.215])*(.7+.6*f2)[...,None]*(r/.5)[...,None],jc);save('jacket_color.png',jc**.80,True)
fh2=(fbm(Q,26,5,12))*.0045;gl=J.mean(-1);save('jacket_normal.png',nrm(fh2+np.where(grey,0,r)*.0012,1.1/2048,1.1/2048,.9),False)
jm=O['jacket'].data;ju=jm.uv_layers.active.data;fl=Cards();jm.calc_loop_triangles();ct=[];jv=[v.co.copy() for v in jm.vertices];jn=[v.normal.copy() for v in jm.vertices]
for t in jm.loop_triangles:
    c=sum((ju[l].uv for l in t.loops),Vector((0,0)))/3;px_=J[min(int((c.y%1)*J.shape[0]),J.shape[0]-1),min(int((c.x%1)*J.shape[1]),J.shape[1]-1)];cz=jv[t.vertices[0]].z
    if px_.max()-px_.min()<.12 and .2<px_[0]<.75 and cz>ZN-.05:ct.append((tuple(t.vertices),t.area))
log('collar faces',len(ct))
if ct:
    cc=np.cumsum([a for _,a in ct])
    for _ in range(4200):
        t=ct[min(int(np.searchsorted(cc,random.random()*cc[-1])),len(ct)-1)][0];a,c=random.random(),random.random()
        if a+c>1:a,c=1-a,1-c
        w=(1-a-c,a,c);p=sum((jv[t[i]]*w[i] for i in range(3)),Vector());q=sum((jn[t[i]]*w[i] for i in range(3)),Vector()).normalized();k=random.uniform(.75,1.15)
        fl.add(p,q,Vector((random.gauss(0,1),random.gauss(0,1),random.gauss(-.3,1))),random.uniform(.007,.013),random.uniform(.006,.010),(.50*k,.41*k,.28*k),.85,.55,2)
    fleece=fl.make('fleece')
# ---------- the splint: two branches and strips of cloth round the left shin
k0=B['lowerleg01.L'].head_local.copy();k1=B['lowerleg02.L'].tail_local.copy();axs=(k1-k0).normalized();sidev=Vector((1,0,0));sidev=(sidev-axs*sidev.dot(axs)).normalized();fw=axs.cross(sidev);ob=[]
bvs=[BVHTree.FromPolygons([tuple(v.co) for v in O[n].data.vertices],[tuple(p.vertices) for p in O[n].data.polygons]) for n in('pants','boots')]
def rad(c,d):
    r=[(h[0]-c).length for h in(x.ray_cast(c+d*.135,-d) for x in bvs) if h[0]];r=[q for q in r if .045<q<.125];return max(r) if r else .075
def tube(pts,rs,name,seg=12,uvv=1):
    vs=[];fs=[];us=[]
    for i,(c,rr_) in enumerate(zip(pts,rs)):
        for j in range(seg+1):a=j/seg*2*math.pi;d=sidev*math.cos(a)+fw*math.sin(a);vs.append(c+d*(rr_(a,d) if callable(rr_) else rr_));us.append((j/seg*uvv,i/len(pts)*uvv))
    for i in range(len(pts)-1):
        for j in range(seg):q=i*(seg+1)+j;fs.append((q,q+1,q+seg+2,q+seg+1))
    m=bpy.data.meshes.new(name);m.from_pydata([tuple(v) for v in vs],[],fs);u=m.uv_layers.new(name='UVMap')
    for l in m.loops:u.data[l.index].uv=us[l.vertex_index]
    m.shade_smooth();o=O.new(name,m);bpy.context.scene.collection.objects.link(o);return o
Ln=(k1-k0).length
for s_ in(1,-1):
    pts=[];rs=[]
    for i in range(13):
        t=-.12+i/12*1.10;c=k0+axs*(Ln*t);rmax=max(rad(k0+axs*(Ln*u),sidev*s_) for u in(.05,.3,.6,.85));pts.append(c+sidev*s_*(rmax+.010+.004*math.sin(t*7+s_))+fw*.006*math.sin(t*9));rs.append(.0125+.0025*math.sin(t*13+s_)-(.011 if i in(0,12) else 0))
    ob.append(tube(pts,rs,f'stick{s_}',10,2))
for t in(.10,.45,.80):
    pts=[];rs=[]
    for i in range(7):
        c=k0+axs*(Ln*t+(i-3)*.0095);
        def f(a,d,c=c,i=i):
            base=rad(c,d);st=.028*max(0,abs(math.cos(a))-.72)/.28;return base+.008+st+.0025*math.sin(i*2.6+a*2)-(.007 if i in(0,6) else 0)
        pts.append(c);rs.append(f)
    ob.append(tube(pts,rs,f'wrap{int(t*100)}',40,3))
log('splint')
# ---------- skin everything to the skeleton, and let hair follow the face
def rigid(o,bone):
    o.vertex_groups.new(name=bone).add(range(len(o.data.vertices)),1,'REPLACE')
for o in(crown,cuff):rigid(o,'head')
for o in ob:rigid(o,'lowerleg01.L')
def follow(o,srcs,body,keys):
    kd=KDTree(len(body.data.vertices))
    for v in body.data.vertices:kd.insert(v.co,v.index)
    kd.balance();gn={g.index:g.name for g in body.vertex_groups};near=[];cache={}
    for i,p in enumerate(srcs):
        k=tuple(p)
        if k not in cache:cache[k]=[(ix,1/(d+1e-4)) for _,ix,d in kd.find_n(p,3)]
        near.append(cache[k])
    for i,nn in enumerate(near):
        s=sum(w for _,w in nn);acc={}
        for ix,w in nn:
            for g in body.data.vertices[ix].groups:
                if gn[g.group] in B:acc[gn[g.group]]=acc.get(gn[g.group],0)+g.weight*w/s
        for n_,w in sorted(acc.items(),key=lambda x:-x[1])[:4]:(o.vertex_groups.get(n_) or o.vertex_groups.new(name=n_)).add([i],w,'REPLACE')
    if keys:
        kb=body.data.shape_keys.key_blocks;bs=np.empty(len(body.data.vertices)*3,np.float32);kb[0].data.foreach_get('co',bs);bs=bs.reshape(-1,3);I=np.array([[a for a,_ in nn] for nn in near]);Wt=np.array([[w for _,w in nn] for nn in near],np.float32);Wt/=Wt.sum(1,keepdims=True)
        o.shape_key_add(name='Basis');me_=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',me_)
        for k in kb[1:]:
            a=np.empty_like(bs).ravel();k.data.foreach_get('co',a);dl=((a.reshape(-1,3)-bs)[I]*Wt[...,None]).sum(1)
            if np.abs(dl).max()>2e-4:n_=o.shape_key_add(name=k.name);n_.data.foreach_set('co',me_+dl.ravel())
follow(hairO,beard.src,head,True)
if ct:follow(fleece,fl.src,O['jacket'],False)
for n in('brows','lashes'):
    o=O[n];o.vertex_groups.clear();follow(o,[v.co.copy() for v in o.data.vertices],head,True)
mm_.to_mesh(me);mm_.free();head.name='face'
for o in O:
    if o.type=='MESH':
        o.parent=rig
        if not any(m.type=='ARMATURE' for m in o.modifiers):o.modifiers.new('a','ARMATURE').object=rig
        o.data.materials.clear();o.data.materials.append(bpy.data.materials.new(o.name));o.data.name=o.name
rig.data.pose_position='POSE';bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=D+'/out/stage2.blend')
bpy.ops.export_scene.gltf(filepath=OUT+'/tomas.glb',export_format='GLB',export_yup=True,export_skins=True,export_morph=True,export_morph_normal=False,export_animations=False,export_materials='PLACEHOLDER',export_rest_position_armature=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_tangents=False)
import shutil
for p,n in(('pants01_cc0/clothes/cortu_cargo_pants/cargo_pants_diff.png','pants_color.png'),('pants01_cc0/clothes/cortu_cargo_pants/cargo_pants_norm.png','pants_normal.png'),('shoes03_ccby/clothes/mindfront_shoes_biker_boots_male/Shoes_Biker_Boots.png','boots_color.png'),('shoes03_ccby/clothes/mindfront_shoes_biker_boots_male/Shoes_Biker_Boots_NRM.png','boots_normal.png'),('skins02_cc0/skins/jartur69_middleage_slavic_male_with_genitals_and_beard/Jartur_mid_old_Slavic_Male_with_Genitals_and_Beard_lsdif_lighter.png','hands_color.png')):shutil.copy(D+'/data/'+p,OUT+'/'+n)
log('done',{o.name:sum(len(p.vertices)-2 for p in o.data.polygons) for o in O if o.type=='MESH'})
