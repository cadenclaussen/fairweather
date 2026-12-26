"""Skin, hair, braid, scarf and the export of Ines. See README.md."""
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from lib import *
import numpy as np,bmesh,random,time
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
T0=time.time();log=lambda *a:print('LOG',round(time.time()-T0,1),*a,flush=True)
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/characters/ines');os.makedirs(OUT,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=D+'/out/ines1.blend')
O=bpy.data.objects;b=O['Ines'];rig=next(o for o in O if o.type=='ARMATURE');rig.data.pose_position='REST';bpy.context.view_layer.update()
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
smooth_up(O['pants'],2);smooth_up(O['sweater'],1)
for n in('jacket','boots','eyes','brows','sweater'):O[n].data.shade_smooth()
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
# ---------- where her hair grows, as a line in front of which there is none: y of the line at each height over the eyes
HL=np.array([(-.095,.050),(-.040,.026),(-.012,-.010),(.012,-.022),(.032,-.032),(.043,-.046),(.051,-.064),(.057,-.080),(.0615,-.5)])
def grows(P,soft=.004):
    z=P[...,2]-ez;z=z-.013*np.exp(-((P[...,0]+.016)/.030)**2)*(P[...,1]<ear0-.02);yb=ear0+np.interp(z,HL[:,0],HL[:,1]);w=(vn(np.asarray(P,np.float32),70,5)-.5)*.007
    return S(-soft,soft,P[...,1]-yb+w)*S(-.092,-.080,z)
Cn=Vector((0,(yF0+.012+co[:,1].max())/2+.004,ez+.045))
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
    src=load(SKIN+'/middleage_lightskinned_female_diffuse.png')[...,:3];H0,W0=src.shape[:2]
    g=(np.arange(R)+.5)/R*span;U,Vv=np.meshgrid(g+lo[0],g+lo[1]);fx=np.clip(U*W0-.5,0,W0-1.01);fy=np.clip(Vv*H0-.5,0,H0-1.01);ix=fx.astype(int);iy=fy.astype(int);tx=(fx-ix)[...,None];ty=(fy-iy)[...,None]
    C=((src[iy,ix]*(1-tx)+src[iy,ix+1]*tx)*(1-ty)+(src[iy+1,ix]*(1-tx)+src[iy+1,ix+1]*tx)*ty).astype(np.float32);del U,Vv,fx,fy,ix,iy,tx,ty
    ax=np.abs(P[...,0]);y=P[...,1];z=P[...,2];ff=S(.02,-.45,N[...,1])
    dx=np.linalg.norm(np.roll(P,-1,1)-np.roll(P,1,1),axis=-1)/2;dy=np.linalg.norm(np.roll(P,-1,0)-np.roll(P,1,0),axis=-1)/2;mx=np.clip(dx,2e-5,4e-4);my=np.clip(dy,2e-5,4e-4)
    warp=(fbm(P,28,3,9)-.45)
    # pores and fine creases; the lines of someone who is outdoors a lot, but not old
    pore=cell(P,900,1);pores=-np.clip(.40-pore,0,1)*1.5e-4*(.35+.9*S(.05,.0,np.abs(ax-.020)+np.abs(z-tip[2]-.005)*.6));fine=-(1-np.abs(fbm(P,460,2,5)*2-1.0).clip(0,1))**4*5e-5
    ang=np.arctan2(z-ez+.002,ax-ex-.016);rad=np.hypot(z-ez+.002,ax-ex-.016);ca=(ang+warp*.7)/.36;crow=-np.exp(-((ca-np.round(ca))/.13)**2)*1.7e-4*S(.0035,.010,rad)*S(.028,.014,rad)*S(1.0,.75,np.abs(ang))
    bag=(ez-z-.013-(ax-ex)**2*-7+warp*.004);und=-np.exp(-(bag/.0011)**2)*2.0e-4*S(.021,.012,np.abs(ax-ex))*ff
    lps=S(1.05,.55,np.hypot(ax/.0265,(z-mz)/.0090)+warp*.25)*S(tip[1]+.030,tip[1]+.022,y);lc=ax/.0021+warp*9+vn(P,260,61)*1.4;crack=-np.exp(-((lc-np.round(lc))/.16)**2)*.8e-4*lps*vn(P,330,62)
    # a cut on her left cheekbone, nearly healed
    A2=np.array([ex+.006,ez-.034]);B2=np.array([ex+.026,ez-.025]);pa=np.stack([P[...,0]-A2[0]+warp*.004,z-A2[1]+warp*.006],-1);ba=B2-A2;tt=np.clip((pa@ba)/(ba@ba),0,1);cd=np.linalg.norm(pa-tt[...,None]*ba,axis=-1);cw=.0011*np.sin(np.pi*np.clip(tt,.02,.98))**.6
    cut=S(cw+.0004,cw-.0004,cd)*ff*S(-.35,.1,vn(P,300,8)-.35);sore=S(.006,.001,cd)*ff
    h=pores*(1-lps*.8)+fine+crow+und+crack+(fbm(P,230,2,7)-.4)*1.5e-4+cut*2.2e-4;h[~M]=0
    save('head_normal.png',nrm(h,mx,my,1.0),False);log('normal map')
    line=np.clip(-(crow+und+crack)/6e-4,0,1)[...,None];C=C*(1-line*.18);C*=(.93+.14*fbm(P,95,4,21))[...,None];C*=(1-np.clip(.34-pore,0,1)*.22)[...,None]
    C=C*np.array([.86,.70,.575])*1.0                                                  # warm brown skin
    red=np.maximum(np.maximum(S(.019,.004,np.sqrt(ax**2+(z-tip[2]-.004)**2+(y-tip[1]-.006)**2)),S(.034,.010,np.sqrt((ax-.041)**2+(z-ez+.038)**2))*.8*ff),S(.062,.072,ax)*S(ez-.05,ez-.02,z)*S(ez+.045,ez+.02,z)*.8);red=red*(.5+.7*fbm(P,70,3,31));C=C*(1-red[...,None]*np.array([.0,.17,.15]))
    eyeS=S(.019,.009,np.hypot((ax-ex)*.8,z-ez+.011))*ff;C=C*(1-eyeS[...,None]*np.array([.13,.18,.12]))
    C=C*(1-lps[...,None]*np.array([.07,.17,.14]))
    fr=np.clip(.23-cell(P,190,51),0,1)*S(.40,.75,vn(P,120,52))*S(.052,.020,ax)*S(ez-.052,ez-.030,z)*S(ez+.004,ez-.010,z)*ff*3.0;C=C*(1-np.clip(fr,0,1)[...,None]*np.array([.16,.26,.30]))
    C=C*(1-sore[...,None]*np.array([.0,.14,.13]));C=C*(1-cut[...,None])+np.array([.27,.085,.06])*cut[...,None]
    root=grows(P,.006)*(.86+.14*vn(P,900,4));C=C*(1-root[...,None])+np.array([.085,.060,.047])*root[...,None]
    for _ in range(10):
        mm=M
        for a,s_ in((0,1),(0,-1),(1,1),(1,-1)):
            r=np.roll(mm,s_,a)&~M;C[r]=np.roll(C,s_,a)[r];M=M|r
    save('head_color.png',C,True)
    ro=.58-.12*S(.03,.0,ax)*ff*S(ez-.05,ez,z)-.07*red+.10*fbm(P,160,2,61)-lps*.10+S(.0,.4,.42-pore)*.1+root*.3;save('head_rough.png',np.repeat(ro[...,None],3,-1),False);log('skin done');del P,N,C,h
    H=load(SKIN+'/middleage_lightskinned_female_diffuse.png')[...,:3];save('hands_color.png',H*np.array([.85,.685,.56])*1.0,True)
# ---------- pictures of hair: strips with many hairs, fewer to the right, and a full one for the braid
def paint(n,W,Hh,cols):
    a=np.zeros((Hh,W,4),np.float32);a[...,:3]=.5;cw=W//len(cols);T=np.arange(Hh)/Hh
    for c,(num,full,ends,wide) in enumerate(cols):
        order=sorted(range(num),key=lambda k:random.random())
        for s in range(num):
            deep=s<num*full;w0=random.uniform(.7,1.4)*wide;x0=(c+.5)*cw+random.uniform(-1,1)*(.40 if deep else .45)*cw;x1=(c+.5)*cw+(x0-(c+.5)*cw)*random.uniform(.55,.95);ln=1-random.random()**(2.6 if deep else 1.2)*ends;br=random.uniform(.50,.70) if deep else random.uniform(.62,1.0);ph=random.uniform(0,6);am=random.uniform(0,.02)*cw
            xc=np.clip(x0+(x1-x0)*T+am*np.sin(T*5+ph),c*cw+3,(c+1)*cw-4);wi=w0*np.clip((ln-T)/.25,0,1)**.7*np.clip((T-random.random()**1.5*.055)/.03,0,1)**.7;m_=int(w0)+2
            for o in range(-m_,m_+1):
                q=np.floor(xc).astype(int)+o;ok=(q>=c*cw+1)&(q<(c+1)*cw-1);q=np.clip(q,0,W-1);d_=np.abs(q-xc);al=np.clip(wi-d_+.5,0,1)*(T<ln)*ok;rr_=np.arange(Hh);over=(al>.45)|(al>a[rr_,q,3]);v=br*(1.06-.38*(d_/max(w0,1))**2)
                a[rr_[over],q[over],:3]=v[over,None];a[rr_,q,3]=np.maximum(a[rr_,q,3],al)
    save(n,a,True)
paint('hair.png',2048,1024,((190,.65,.30,5.5),(120,.5,.55,4.5),(52,.3,.8,3.6),(9,0,.7,2.8)))
yy,xx=np.mgrid[0:512,0:512]/512.;rr=np.zeros((512,512),np.float32)
for f,am in((23,.5),(61,.3),(117,.2)):
    for k in range(3):
        ph=np.random.rand(f);t=(xx*f+k*.33+.12*np.sin(yy*2*np.pi+k*2))%f;i=t.astype(int)%f;fr_=t%1;rr=rr+am/3*(ph[i]*(1-fr_)+ph[(i+1)%f]*fr_)
save('braid_color.png',np.repeat((.30+.85*rr)[...,None],3,-1),True);save('braid_normal.png',nrm(rr*.0011,.04/512,.05/512,1.0),False);log('hair pictures')
class Cards:
    def __init__(s):s.v=[];s.f=[];s.u=[];s.c=[];s.n=[];s.src=[]
    def path(s,pts,nrms,w,col,c,root,dark=None):
        b0=len(s.v);m=len(pts)
        for i in range(m):
            d=(pts[min(i+1,m-1)]-pts[max(i-1,0)]).normalized();n=nrms[i];sd=n.cross(d)
            sd=sd.normalized() if sd.length>1e-6 else Vector((1,0,0));n=d.cross(sd).normalized();n=n if n.dot(nrms[i])>0 else -n;t=i/(m-1);k_=1 if dark is None else dark[i];ww=w(t) if callable(w) else w
            for k in(0,1):
                s.v.append(pts[i]+sd*(ww*(k-.5)));s.u.append(((c+.02+k*.96)/4,t*.985+.007));s.c.append(tuple(q*k_ for q in col));s.n.append((n+sd*(k-.5)*.7).normalized());s.src.append(root)
        for i in range(m-1):a=b0+2*i;s.f.append((a,a+1,a+3,a+2))
    def make(s,name):return build(name,s.v,s.f,s.u,s.c,s.n)
def build(name,v,f,u,c=None,n=None):
    m=bpy.data.meshes.new(name);m.from_pydata([tuple(q) for q in v],[],f);uv_=m.uv_layers.new(name='UVMap')
    for l in m.loops:uv_.data[l.index].uv=u[l.vertex_index]
    if c:
        ca=m.color_attributes.new('Color','FLOAT_COLOR','POINT')
        for i,q in enumerate(c):ca.data[i].color=(*q,1)
    m.shade_smooth()
    if n:m.normals_split_custom_set_from_vertices([tuple(q) for q in n])
    o=O.new(name,m);bpy.context.scene.collection.objects.link(o);return o
V3=[v.co.copy() for v in me.vertices];N3=[v.normal.copy() for v in me.vertices];hb=BVHTree.FromPolygons([tuple(v) for v in V3],[tuple(p.vertices) for p in me.polygons])
# ---------- the shape of her head without the ears, as a distance for every direction: a is round from the front to her left, e is up
NA,NE=180,86;dg=math.radians;EL=lambda i:-75+165*i/(NE-1)
way=lambda a,e:Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))
def ang(d):return math.atan2(d.x,-d.y),math.asin(max(-1,min(1,d.z)))
RA=np.zeros((NE,NA))
for i in range(NE):
    for j in range(NA):
        d=way(2*math.pi*j/NA,dg(EL(i)));h_=hb.ray_cast(Cn+d*.3,-d);RA[i,j]=(h_[0]-Cn).length if h_[0] else np.nan
for i in range(NE-1,-1,-1):
    k=np.isnan(RA[i]);RA[i,k]=RA[min(i+1,NE-1),k]
azd=np.arange(NA)*2;azs=np.where(azd>180,azd-360,azd);R2=RA.copy()
for i in range(NE):
    if -50<EL(i)<14:
        mn=np.min([np.roll(RA[i],k) for k in range(-13,14)],0);w=S(68,80,np.abs(azs))*S(142,130,np.abs(azs));R2[i]=RA[i]*(1-w)+np.minimum(RA[i],mn+.004)*w
for _ in range(5):R2=(R2*2+np.roll(R2,1,1)+np.roll(R2,-1,1)+np.vstack([R2[:1],R2[:-1]])+np.vstack([R2[1:],R2[-1:]]))/6
def Rd(d):
    a,e=ang(d);x=(math.degrees(a)%360)/2;yv=min(max((math.degrees(e)+75)/165*(NE-1),0),NE-1.001);i=int(yv);j=int(x)%NA;u=x-int(x);v=yv-i;j2=(j+1)%NA
    return (R2[i,j]*(1-u)+R2[i,j2]*u)*(1-v)+(R2[i+1,j]*(1-u)+R2[i+1,j2]*u)*v
earv=[v for v in V3 if abs(v.x)>.074 and abs(v.z-ez)<.045 and abs(v.y-ear0)<.035];et=max(v.z for v in earv);ey=sum(v.y for v in earv)/len(earv);er=max(abs(v.x) for v in earv)
ea,ee=ang((Vector((er,ey,et+.004))-Cn).normalized());log('ear',et-ez,math.degrees(ea),math.degrees(ee),'chin',float(chin.min())-ez)
azh=np.arange(0,361,3);HE=[]
for a_ in azh:
    ds=[way(dg(float(a_)),dg(e_)) for e_ in range(-60,70)];pp=np.array([Cn+d*Rd(d) for d in ds],np.float32);g_=grows(pp);k=np.nonzero(g_<.5)[0];front=min(a_,360-a_)<78
    HE.append((range(-60,70)[k.max()]+1) if len(k) and front else -80)
HE=np.array(HE,float)
for _ in range(3):
    m_=HE>-70;HE[1:-1]=np.where(m_[1:-1]&m_[2:]&m_[:-2],(HE[:-2]+HE[1:-1]*2+HE[2:])/4,HE[1:-1])
log('hairline',[int(q) for q in HE[:28]])
edge_at=lambda a:float(np.interp(math.degrees(a)%360,azh,HE))
def over_ear(d):
    a,e=ang(d);lift=math.exp(-((abs(a)-ea-.03)/dg(25))**6);low=max(dg(-80)+(ee+dg(4)-dg(-80))*lift,dg(edge_at(a)),dg(float(np.interp(math.degrees(abs(a)),[88,96,112,135,163,180],[-80,-27,-29,-37,-46,-47]))))
    k=dg(5);e2=e+k*math.log(1+math.exp(min((low-e)/k,40)));return way(a,min(e2,dg(89.5)))
def slerp(a,b,t):
    w=a.angle(b)
    return a.copy() if w<1e-4 else (a*math.sin((1-t)*w)+b*math.sin(t*w))/math.sin(w)
me.calc_loop_triangles();gv=grows(co);tri=[tuple(t.vertices) for t in me.loop_triangles if min(gv[i] for i in t.vertices)>.35 and all((V3[i]-Cn).length<Rd((V3[i]-Cn).normalized())+.010 for i in t.vertices)]
ar=[((V3[t[1]]-V3[t[0]]).cross(V3[t[2]]-V3[t[0]])).length for t in tri];cum=np.cumsum(ar)
def pick():
    t=tri[min(int(np.searchsorted(cum,random.random()*cum[-1])),len(tri)-1)];a,c=random.random(),random.random()
    if a+c>1:a,c=1-a,1-c
    return V3[t[0]]*(1-a-c)+V3[t[1]]*a+V3[t[2]]*c
def shade(k=1):
    q=random.uniform(.90,1.10)*k;return tuple(v*q for v in random.choice([(.074,.043,.027),(.062,.036,.023),(.088,.051,.032),(.052,.031,.021)]))
GA=way(dg(163),dg(-45));GP=Cn+GA*(Rd(GA)+.016);PART=-.016;hair=Cards()
gn=lambda p:float(S(ez+.04,ez+.085,p.z)) if p.y<Cn.y+.01 else 1.
def comb(p,layer,seg=16):
    """from its root over the head to where the braid begins"""
    d0=(p-Cn).normalized();side=1 if p.x>PART else -1;fr=S(.03,-.05,p.y-Cn.y)*S(ez+.01,ez+.05,p.z);dc=(slerp(d0,GA,.40)+Vector((side*.62*fr,.05,-.05*fr))).normalized();disc=Vector((random.gauss(0,.006),random.gauss(0,.005),random.gauss(0,.006)))
    lump=random.uniform(.6,1.2);pts=[];nn=[];r0=(p-Cn).length-Rd(d0)
    for i in range(seg):
        t=i/(seg-1);t=t**.92;d=slerp(slerp(d0,dc,t),slerp(dc,GA,t),t).normalized();d=over_ear(d) if i>1 else d
        o=.0010*(1-t)+layer*float(S(0,.16,t))+.0075*lump*math.sin(math.pi*min(t*1.12,1))*(.55+.45*fr);q=Cn+d*(Rd(d)+o+r0*(1-t)**8);w=float(S(.80,1.0,t));pts.append(q.lerp(GP+disc,w));nn.append(d)
    return pts,nn
n=0
for layer,num,c_ in((.0025,760,(0,)),(.0050,760,(0,1)),(.0075,560,(1,2))):
    for _ in range(num):
        p=pick()
        for _ in range(30):
            d_=(p-Cn).normalized();az_=math.atan2(d_.x,-d_.y)
            if abs(az_)>dg(80) or math.degrees(math.asin(d_.z))>edge_at(az_)+random.uniform(1.0,4.0):break
            p=pick()
        pts,nn=comb(p,layer);wd=random.uniform(.011,.015) if c_==(0,) else random.uniform(.008,.012);hair.path(pts,nn,lambda t,wd=wd,h0=float(S(.75,.15,gn(p))):wd*(1-.35*t)*(1-.55*h0*(1-float(S(0,.30,t)))),shade(.70+layer*40),random.choice(c_) if gn(p)>.6 else random.choice((2,2,3)),p);n+=1
crown=[v for v in V3 if v.z>Cn.z+.052 and -.055<v.y-Cn.y<.035 and abs(v.x)<.040]
for _ in range(240):
    p=random.choice(crown)+Vector((random.gauss(0,.003),random.gauss(0,.003),0));pts,nn=comb(p,random.uniform(.003,.007));hair.path(pts,nn,lambda t:.012*(1-.3*t),shade(.95),random.choice((0,0,1)),p)
edge=[i for i in range(len(V3)) if .35<gv[i]<.8 and V3[i].z>ez-.005 and (V3[i]-Cn).length<Rd((V3[i]-Cn).normalized())+.008]
for _ in range(1100):                                   # finer hair along the hairline
    p=V3[random.choice(edge)]+Vector((random.gauss(0,.002),random.gauss(0,.002),random.gauss(0,.001)));pts,nn=comb(p,random.uniform(.001,.005));hair.path(pts,nn,lambda t:.0065*(.45+.55*float(S(0,.25,t))),shade(.9),random.choice((2,3,3)),p)
for _ in range(110):                                   # single hairs that stand off
    p=pick();pts,nn=comb(p,random.uniform(.010,.017),12);m_=random.randint(6,12);hair.path(pts[:m_],nn[:m_],random.uniform(.004,.008),shade(1.1),3,p)
def lock(a0,e0,am,em,a1,e1,num,out,wide):
    """hair that has come loose beside her face: from the hairline, past the outer corner of her eye, down along her cheek"""
    ph=random.uniform(0,3)
    for k in range(num):
        j=lambda s:random.gauss(0,s);u_=(k+.5)/num-.5;dl=[way(dg(a_+u_*sp+j(.5)),dg(e_+j(1.0))) for a_,e_,sp in((a0,e0,7),(am,em,5),(a1,e1,4))];l=random.uniform(.70,1.0);pts=[];nn=[];hm=0
        for i in range(18):
            t=i/17*l;d=slerp(slerp(dl[0],dl[1],t),slerp(dl[1],dl[2],t),t).normalized();q=Cn+d*(Rd(d)+.0012+out*math.sin(math.pi*min(t*1.02,1))**.7+.0016*math.sin(t*8+ph)+.0012*(k%3)+.005*t*t);hq=math.hypot(q.x,q.y-Cn.y);hm=max(hm,hq);q=Vector((q.x/hq*(hq+(hm*.985-hq)*.9),Cn.y+(q.y-Cn.y)/hq*(hq+(hm*.985-hq)*.9),q.z)) if hq<hm else q
            pts.append(q);nn.append(d)
        hair.path(pts,nn,lambda t:wide*(1-.72*t**1.5),shade(1.0),random.choice((0,1,1,2)),Cn+dl[0]*Rd(dl[0]))
for sg in(1,-1):
    e_=lambda a_:edge_at(dg(sg*a_))+3
    lock(sg*47,e_(47),sg*56,-12,sg*(57 if sg>0 else 60),-46 if sg>0 else -40,10,.010,.0080);lock(sg*40,e_(40),sg*52,-2,sg*(50 if sg<0 else 53),-24,3,.014,.0050)
hairO=hair.make('hair');log('hair cards',n,'faces',len(hair.f))
bw=[v.co.copy() for v in O['brows'].data.vertices];O.remove(O['brows']);brow=Cards()
for sg in(1,-1):
    vs_=sorted([v for v in bw if v.x*sg>0],key=lambda v:abs(v.x));xa,xb=abs(vs_[0].x),abs(vs_[-1].x);bins=[[v for v in vs_ if xa+(xb-xa)*k/10<=abs(v.x)<=xa+(xb-xa)*(k+1)/10+1e-6] for k in range(10)];mid=[(sum(v.z for v in b_)/len(b_),max(v.z for v in b_)-min(v.z for v in b_)) for b_ in bins]
    for _ in range(300):
        t=random.random()**1.15;k=min(int(t*10),9);k2=min(k+1,9);fz_=t*10-k;zc=mid[k][0]*(1-fz_)+mid[k2][0]*fz_;hh=min(mid[k][1]*(1-fz_)+mid[k2][1]*fz_,.0070)*(1-.60*t);x=sg*(xa+.002+(xb-xa-.007)*t);z=zc+random.gauss(0,.24)*hh
        h_=hb.ray_cast(Vector((x,-.6,z)),Vector((0,1,0)))
        if not h_[0]:continue
        n_=h_[1];n_=n_ if n_.y<0 else -n_;up=(1-t)**1.5*1.5-.30*t+random.gauss(0,.12)-.8*(z-zc)/max(hh,.002);d=Vector((sg*1.0,0,up));d=(d-n_*d.dot(n_)).normalized();l=random.uniform(.0055,.0085)*(1-.25*t);P_=[h_[0]+d*(l*q)+n_*(.0003+.0011*math.sin(q*2.4)) for q in(0,.35,.7,1)];brow.path(P_,[n_]*4,.0016,shade(.72),3,h_[0])
brow.make('brows')
# ---------- clothes: only what shows of the jumper; the jacket dark blue, its bands dull silver
nk=[v for v in V3 if abs(v.z-(ZN+.03))<.01];NC0=sum(nk,Vector())/len(nk);sw=O['sweater'];bm=bmesh.new();bm.from_mesh(sw.data);bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<ZN-.045 or math.hypot(v.co.x,v.co.y-NC0.y)>.088],context='VERTS');bm.to_mesh(sw.data);bm.free()
J=load(glob.glob(D+'/data/suits03_cc-by/clothes/elvs_emt_uniform_jacket_female/rescueteam_jacket.png')[0])[...,:3];sat=J.max(-1)-J.min(-1);r=J[...,0];grey=(sat<.10)&(r>.25)&(r<.80);jj,ii=np.mgrid[0:J.shape[0],0:J.shape[1]];Q=np.stack([ii/J.shape[1],jj/J.shape[0],np.zeros_like(r)],-1).astype(np.float32)
jm=O['jacket'].data;ju=jm.uv_layers.active.data;jm.calc_loop_triangles();col=np.zeros(r.shape,bool)
for t in jm.loop_triangles:
    if min(jm.vertices[i].co.z for i in t.vertices)>ZN-.075 and abs(jm.vertices[t.vertices[0]].co.x)<.13:
        q=np.array([ju[l].uv for l in t.loops])%1*np.array([J.shape[1],J.shape[0]]);x0,y0=np.floor(q.min(0)).astype(int)-1;x1,y1=np.ceil(q.max(0)).astype(int)+2
        if (x1-x0)*(y1-y0)<90000:col[max(y0,0):y1,max(x0,0):x1]=True
sh=np.clip(r,.25,1);f1=fbm(Q,9,5,3);f2=fbm(Q,60,3,8);jc=np.array([.070,.105,.165])*(sh**1.3)[...,None]*(.75+.5*f1+.2*f2)[...,None];dirt=S(.55,.75,fbm(Q,14,5,77))[...,None];jc=jc*(1-dirt*.35)+np.array([.10,.085,.065])*dirt*.22
strip=(ii/J.shape[1]>.526)&(jj/J.shape[0]>.845)&(jj/J.shape[0]<.895)&(sat<.1);band=((grey&~col)|strip)[...,None];jc=np.where(band,np.array([.33,.335,.325])*(.55+.8*f1+.2*f2)[...,None]*np.where(strip,(r/.88)**3*1.5,r/.5)[...,None],jc);jc=np.where((grey&col)[...,None],np.array([.045,.055,.075])*(.6+.8*f2)[...,None]*(r/.4)[...,None],jc);save('jacket_color.png',np.clip(jc,0,1)**.80,True)
fh2=(fbm(Q,26,5,12))*.0045;save('jacket_normal.png',nrm(fh2+np.where(grey,0,r)*.0012,1.1/2048,1.1/2048,.9),False);log('jacket')
# ---------- the collar stood wide open: it comes in to her neck
nk=[v for v in V3 if abs(v.z-(ZN+.03))<.01];NC=sum(nk,Vector())/len(nk);swt=BVHTree.FromPolygons([tuple(v.co) for v in O['sweater'].data.vertices],[tuple(p.vertices) for p in O['sweater'].data.polygons])
def bare(a,z):
    d=Vector((math.sin(a),-math.cos(a),0));c=Vector((0,NC.y,z));b_=.045
    for t in(swt,hb):
        h_=t.ray_cast(c+d*.13,-d)
        if h_[0] and (h_[0]-c).length<.125:b_=max(b_,(h_[0]-c).length)
    return b_
BZ=[ZN-.02+.012*i for i in range(12)];BT=np.array([[bare(2*math.pi*j/36,z) for j in range(36)] for z in BZ])
for _ in range(3):BT=(BT*2+np.roll(BT,1,1)+np.roll(BT,-1,1))/4
jz=max(v.co.z for v in jm.vertices)
def at_neck(a,z):                                       # between the measured places, without steps
    a=math.degrees(a)%360/10;j_=int(a);f_=a-j_;h_=min(max((z-BZ[0])/.012,0),10.999);i=int(h_);g_=h_-i;row=lambda n_:BT[n_][j_%36]*(1-f_)+BT[n_][(j_+1)%36]*f_
    return row(i)*(1-g_)+row(i+1)*g_
flap=set()                                              # the collar itself lies on the shoulder cloth
for p_ in jm.polygons:
    uv0=[ju[l_].uv for l_ in p_.loop_indices];uu=sum(q.x for q in uv0)/len(uv0)%1;vv=sum(q.y for q in uv0)/len(uv0)%1
    if (grey&col)[int(vv*(r.shape[0]-1)),int(uu*(r.shape[1]-1))]:flap|=set(p_.vertices)
log('collar',len(flap))
for v in jm.vertices:
    x,y_,z=v.co;q=Vector((x,y_-NC.y,0));l=q.length;k=float(S(ZN-.028,ZN+.022,z))*float(S(.19,.13,l))
    if k>0:
        b_=at_neck(math.atan2(x,-(y_-NC.y)),z);want=b_+.017+.55*max(0,l-b_-.017);v.co=(x*(1-k)+q.x/l*min(l,want)*k,y_*(1-k)+(NC.y+q.y/l*min(l,want))*k,z-.012*k*float(S(jz-.05,jz,z)))
    if v.index in flap:v.co+=q/l*.004+Vector((0,0,.005*float(S(.075,.12,l))))
blue=BVHTree.FromPolygons([tuple(v.co) for v in jm.vertices],[tuple(p_.vertices) for p_ in jm.polygons if not any(i in flap for i in p_.vertices)]);up_={}
for i in flap:
    p_=jm.vertices[i].co
    if p_.y<NC.y-.03 or p_.z<ZN-.09:continue
    d=(Vector((p_.x,p_.y-NC.y,0)).normalized()*.6+Vector((0,0,.8))).normalized();h_=blue.ray_cast(p_+d*.07,-d,.14)
    if h_[0]:
        w=(h_[0]-p_).dot(d)+.0055
        if w>0:up_[i]=d*w
near={i:set() for i in flap}
for e in jm.edges:
    a_,b_=e.vertices
    if a_ in near and b_ in near:near[a_].add(b_);near[b_].add(a_)
for _ in range(4):                                       # and its neighbours come along, so that it stays one piece of cloth
    new={}
    for i in flap:
        if near[i]:
            m_=sum((up_.get(j,Vector()) for j in near[i]),Vector())/len(near[i]);o_=up_.get(i,Vector());new[i]=m_ if m_.length>o_.length else o_
    up_=new
for i,d in up_.items():jm.vertices[i].co+=d
log('collar lifted',max(d.length for d in up_.values()))
pm=O['pants'].data;pu=pm.uv_layers.active.data            # the hem had no picture of its own and smeared one line of it
for p_ in pm.polygons:
    if p_.center.z<.10 and max(pu[l_].uv.y for l_ in p_.loop_indices)<.04:
        for l_,i in zip(p_.loop_indices,p_.vertices):
            if pm.vertices[i].co.z<p_.center.z:pu[l_].uv.y+=.055
jm.update()
# ---------- the scarf: twice round the collar, one end down her right side
tree=lambda n:BVHTree.FromPolygons([tuple(v.co) for v in O[n].data.vertices],[tuple(p.vertices) for p in O[n].data.polygons])
worn=[tree('jacket'),tree('sweater'),hb];chinz=float(chin.min()) if len(chin) else ez-.118;chinz=max(chinz,ez-.125)
def girth(a,z):
    d=Vector((math.sin(a),-math.cos(a),0));c=Vector((0,NC.y,z));best=.05
    for t in worn[:2]+[hb]:
        h_=t.ray_cast(c+d*.17,-d)
        if h_[0] and (h_[0]-c).length<.150:best=max(best,(h_[0]-c).length)
    return best
zf=chinz-.030;log('scarf front',zf-ez,'collar',max(v.co.z for v in jm.vertices)-ez)
line_=[];TW=2.0;a0=dg(-22-720);M_=120
for i in range(M_+1):
    t=i/M_;a=a0+t*TW*2*math.pi+0;lay=t*TW;back=(1-math.cos(a))/2;z_=zf+.030*back-(.021*lay-.008)+.007*math.sin(a*2+1)+.004*math.sin(a*3.3)
    g=max(girth(a+dg(k),z_+dz) for k in(-14,0,14) for dz in(-.018,0,.018));line_.append([a,g+.010+.009*lay+.0035*math.sin(a*1.7+2),z_])
for _ in range(14):
    g=[l[1] for l in line_]
    for i in range(1,M_):line_[i][1]=max(g[i]*.0+ (g[i-1]+g[i]*2+g[i+1])/4,g[i]-.004)
SP=[Vector((math.sin(a)*g,NC.y-math.cos(a)*g,z)) for a,g,z in line_];SN=[Vector((math.sin(a),-math.cos(a),.12)).normalized() for a,_,_ in line_];SF=[0.]*len(SP)
def out_of(p,trees,r):
    """pushes a point out of the clothes until it is r from them"""
    n=Vector()
    for _ in range(3):
        for t in trees:
            l,q,_i,ds=t.find_nearest(p)
            if l is None:continue
            s_=1 if (p-l).dot(q)>0 else -1
            if s_*ds<r:p=l+q*r;n+=q
            elif ds<r*2.5:n+=(p-l).normalized()*.3
    return p,n
def chest(x,z,w):
    ys=[]
    for dx_ in(-w,-w/2,0,w/2,w):
        for dz_ in(-.03,-.015,0,.015,.03):
            h_=worn[0].ray_cast(Vector((x+dx_,-.7,z+dz_)),Vector((0,1,0)))
            if h_[0]:ys.append(h_[0].y)
    return min(ys) if ys else NC.y-.1
last=SP[-1];p0=last.copy();d_=(SP[-1]-SP[-2]).normalized();tail=[];p=p0.copy();dirn=d_.copy()
for i in range(34):                                    # it turns down over the loops and lies on her chest
    dirn=(dirn*.72+Vector((.02,-.02,-1))*.28).normalized();p=p+dirn*.0125;p.y=min(p.y,chest(p.x,p.z,.05)-.0085);tail.append(p.copy())
for _ in range(6):
    for i in range(1,len(tail)-1):tail[i]=(tail[i-1]+tail[i]*2+tail[i+1])/4;tail[i].y=min(tail[i].y,chest(tail[i].x,tail[i].z,.05)-.0085)
tn=[Vector((.0,-1,.05)).normalized() for q in tail]
for _ in range(8):tn=[(tn[max(i-1,0)]+tn[i]+tn[min(i+1,len(tn)-1)]).normalized() for i in range(len(tn))]
SP+=tail;SN+=[(SN[M_]*(1-float(S(0,8,i)))+q*float(S(0,12,i))).normalized() for i,q in enumerate(tn)];SF+=[float(S(1,15,i)) for i in range(len(tail))]
v=[];f=[];u=[];c=[];SD=40;ln_=0;fz=lambda x,y_,s:float(vn(np.array([x,y_,0],np.float32)+3,1,s))
for i,q in enumerate(SP):
    ln_+=(q-SP[i-1]).length if i else 0;tg=(SP[min(i+1,len(SP)-1)]-SP[max(i-1,0)]).normalized();nm=(SN[i]-tg*SN[i].dot(tg)).normalized();sd=tg.cross(nm).normalized();fl=SF[i];hw=(.034+.006*math.sin(ln_*8.3+1))*(1-fl)+.064*fl;th=(.0145+.003*math.sin(ln_*13))*(1-fl)+.0055*fl;end=1-.97*float(S(len(SP)-1.6,len(SP)-1,i))-.97*float(S(1.6,0,i))
    for k in range(SD+1):
        a=k/SD*2*math.pi;ca_,sa=math.cos(a),math.sin(a);cx=math.copysign(abs(ca_)**.8,ca_);sx=math.copysign(abs(sa)**.5,sa)
        ph=ln_*9;fold=(.0080*math.sin(cx*5.5+math.sin(ph*.55)*2.0+2.6*fz(ln_*5,0,3))+.0040*math.sin(cx*11+ph*.9+3*fz(ln_*9,1,4))+.0060*(fz(ln_*13,cx*1.6,9)-.5))*(1-.72*fl)*(1 if sa>0 else .3);fold+=.004*(fz(ln_*22,cx*3+5,6)-.5)
        o_=sx*th*end+fold*end*(1-abs(cx)**3)+(.006*math.sin(ln_*21)*cx*fl);v.append(q+sd*(cx*hw*(.55+.45*end))+nm*o_);u.append((ln_*2.1,k/SD*2));b_=min(1,max(.45,.82+fold*30));c.append((b_,b_,b_))
for i in range(len(SP)-1):
    for k in range(SD):q=i*(SD+1)+k;f.append((q,q+SD+2,q+1) if 0 else (q,q+1,q+SD+2,q+SD+1))
scarf=build('scarf',v,f,u,c);bm=bmesh.new();bm.from_mesh(scarf.data);bm.normal_update();bm.faces.ensure_lookup_table()
q=bm.faces[len(bm.faces)//4+3];mid_=SP[(len(bm.faces)//4+3)//SD]
if (q.calc_center_median()-mid_).dot(q.normal)<0:bmesh.ops.reverse_faces(bm,faces=bm.faces[:]);log('scarf turned')
bm.to_mesh(scarf.data);bm.free();scarf.data.shade_smooth();log('scarf',round(ln_,2),'m')
# ---------- the braid: from the nape over her left shoulder. One for with the scarf, one for without
def under_scarf(q):
    """where a loop of the scarf passes, the braid lies between it and the coat, not outside it"""
    k=min(range(M_),key=lambda i:(SP[i]-q).length_squared);v_=q-SP[k]
    if abs(v_.z)>.050 or v_.length>.075:return q
    o=Vector((SP[k].x,SP[k].y-NC.y,0));l=o.length;o=o/l;w=float(S(.050,.030,abs(v_.z)));a=Vector((q.x,q.y-NC.y,0)).dot(o)
    return q-o*max(0,a-(l-.004))*w
def braid(name,trees,ctrl,L):
    pts=[]
    for i in range(len(ctrl)-1):
        a,b_,c_,d_=(ctrl[max(i-1,0)],ctrl[i],ctrl[i+1],ctrl[min(i+2,len(ctrl)-1)])
        for k in range(12):t=k/12;pts.append(.5*((2*b_)+(c_-a)*t+(2*a-5*b_+4*c_-d_)*t*t+(3*b_-a-3*c_+d_)*t**3))
    pts.append(ctrl[-1]);ns=[Vector((.35,.9,.2)).normalized()]*len(pts)
    for go in range(26):
        for i in range(2,len(pts)):
            q=pts[i] if i==len(pts)-1 else (pts[i-1]+pts[i]*2+pts[i+1])/4;
            if q.z<ZN-.055 and q.y<NC.y-.03:
                yy_=chest(q.x,q.z,.012)-.0150
                nq=Vector((0,-1,0));q=Vector((q.x,min(q.y,yy_) if q.y>yy_ else max(q.y-.0,yy_-.004),q.z))
            else:q,nq=out_of(q,trees[:3],.0185)
            if len(trees)>3:
                q=under_scarf(q)
            pts[i]=q
            if nq.length>0:ns[i]=nq.normalized()
        if go%4==3:                                      # the points stay evenly apart, or it bunches up where it is pushed
            ac=[0]
            for i in range(1,len(pts)):ac.append(ac[-1]+(pts[i]-pts[i-1]).length)
            new=[];nw=[]
            for i in range(len(pts)):
                s_=ac[-1]*i/(len(pts)-1);k_=min(max(int(np.searchsorted(ac,s_)),1),len(pts)-1);f_=(s_-ac[k_-1])/max(ac[k_]-ac[k_-1],1e-9);new.append(pts[k_-1].lerp(pts[k_],f_));nw.append(ns[k_-1].lerp(ns[k_],f_))
            pts=new;ns=nw
    for again in range(3):                               # no kinks: smooth, and only out again where it would touch
        for _ in range(16):pts=[pts[0]]+[(pts[i-1]+pts[i]*2+pts[i+1])/4 for i in range(1,len(pts)-1)]+[pts[-1]]
        for i in range(2,len(pts)):
            q=pts[i]
            if q.z<ZN-.055 and q.y<NC.y-.03:q=Vector((q.x,min(q.y,chest(q.x,q.z,.010)-.0135),q.z))
            else:q=out_of(q,trees[:3],.0165)[0]
            pts[i]=under_scarf(q) if len(trees)>3 else q
    for _ in range(5):pts=[pts[0]]+[(pts[i-1]+pts[i]*2+pts[i+1])/4 for i in range(1,len(pts)-1)]+[pts[-1]]
    for _ in range(30):ns=[(ns[max(i-1,0)]+ns[i]+ns[min(i+1,len(ns)-1)]).normalized() for i in range(len(ns))]
    acc=[0]
    for i in range(1,len(pts)):acc.append(acc[-1]+(pts[i]-pts[i-1]).length)
    L=min(L,acc[-1]);at=lambda s,A:A[-1] if s>=acc[-1] else (lambda i:A[i-1].lerp(A[i],(s-acc[i-1])/(acc[i]-acc[i-1])))(max(1,int(np.searchsorted(acc,s,side='right'))))
    N_=int(L/.0028);v=[];f=[];u=[];c=[];sv=[];SD=18;PI2=2*math.pi;fly=Cards()
    def frame(s):
        q=at(s,pts);tg=(at(min(s+.004,L),pts)-at(max(s-.004,0),pts)).normalized();nm=at(s,ns);nm=(nm-tg*nm.dot(tg)).normalized();return q,tg,nm,tg.cross(nm)
    def strand(s,j):
        q,tg,nm,sd=frame(s);k=1.12-.42*s/L;ph=PI2*(s/.058+j/3);return q+sd*(.0118*k*math.sin(ph))+nm*(.0080*k*math.sin(2*ph)),nm,sd,k,math.sin(2*ph)
    for j in range(3):
        b0=len(v)
        for i in range(N_+1):
            s=L*i/N_;p,nm,sd,k,dep=strand(s,j);p2=strand(min(s+.002,L),j)[0];p1=strand(max(s-.002,0),j)[0];tg=(p2-p1).normalized();n1=(nm-tg*nm.dot(tg)).normalized();s1=tg.cross(n1);pin=1-.55*float(S(L-.012,L,s))
            for m in range(SD+1):
                a=m/SD*PI2;r1=.0108*k*pin;r2=.0074*k*pin;v.append(p+s1*(math.cos(a)*r1)+n1*(math.sin(a)*r2));u.append((m/SD+j*.31+s*2.2,s*9));q_=(.66+.30*dep*.5+.22*max(0,math.sin(a)))*random.uniform(.96,1.04);c.append((.074*q_,.043*q_,.027*q_));sv.append(s)
        for i in range(N_):
            for m in range(SD):q=b0+i*(SD+1)+m;f.append((q,q+SD+1,q+SD+2,q+1))
    b0=len(v)                                             # what is seen between the strands is hair too
    for i in range(N_+1):
        s=L*i/N_;q,tg,nm,sd=frame(s);k=1.12-.42*s/L
        for m in range(SD+1):a=m/SD*PI2;v.append(q+sd*(math.cos(a)*.0125*k)+nm*(math.sin(a)*.0052*k));u.append((m/SD+s*2.2,s*9));c.append((.026,.015,.010));sv.append(s)
    for i in range(N_):
        for m in range(SD):q=b0+i*(SD+1)+m;f.append((q,q+SD+1,q+SD+2,q+1))
    o=build(name,v,f,u,c)
    # hairs that stick out of it, and the loose end
    ss=[]
    for _ in range(150):
        s=random.uniform(.01,L-.02);j=random.randrange(3);l=random.uniform(.018,.040);P_=[];Nn=[];lift=random.uniform(.004,.011);sg=random.choice((-1,1))
        for i in range(6):
            t=i/5;p,nm,sd,k,dep=strand(min(s+l*t,L),j);P_.append(p+(nm*random.uniform(.8,1)+sd*sg*.8).normalized()*(.0085*k+lift*t*t));Nn.append(nm)
        if len(trees)>3 and min((SP[i]-q).length for i in range(0,M_+1,2) for q in P_)<.078:continue
        n0=len(fly.v);fly.path(P_,Nn,random.uniform(.0022,.0036),shade(1.0),3,P_[0]);ss+=[s]*(len(fly.v)-n0)
    qe,te,ne,se=frame(L)
    for _ in range(46):
        a=random.uniform(0,PI2);rr_=random.uniform(0,.0055);l=random.uniform(.045,.072);P_=[];Nn=[];dr=(se*math.cos(a)+ne*math.sin(a))
        for i in range(7):
            t=i/6;q=qe+te*(l*t-.004)+dr*(rr_+.0085*math.sin(math.pi*min(t*1.1,1))**1*(.5+rr_*90)*(1-t*.55))+Vector((0,0,-.004*t));q=out_of(q,trees[:1],.003)[0];P_.append(q);Nn.append((dr+ne*.6).normalized())
        n0=len(fly.v);fly.path(P_,Nn,lambda t:.010*(1-.4*t),shade(.95),random.choice((0,1,2)),P_[0]);ss+=[L]*(len(fly.v)-n0)
    fo=fly.make(name+'_loose');v=[];f=[];u=[]                     # the cord it is tied with
    for i in range(61):
        t=i/60;q=qe+te*(-.007+.010*t);a=t*PI2*4;cc=q+(se*math.cos(a)*1.15+ne*math.sin(a))*.0078;tg=(-se*math.sin(a)*1.15+ne*math.cos(a)).normalized();o1=(cc-q).normalized()
        for m in range(7):b_=m/6*PI2;v.append(cc+o1*(math.cos(b_)*.0016)+te*(math.sin(b_)*.0016));u.append((t*12,m/6))
    for i in range(60):
        for m in range(6):q=i*7+m;f.append((q,q+1,q+8,q+7))
    to=build(name+'_cord',v,f,u);return (o,sv),(fo,ss),(to,[L]*len(to.data.vertices)),pts,acc,L
def way_to(front,z):                                    # a point on the front of the coat
    h_=worn[0].ray_cast(Vector((front,-.6,z)),Vector((0,1,0)));return h_[0]+Vector((0,-.02,0)) if h_[0] else Vector((front,-.12,z))
top_=max(v.co.z for v in jm.vertices);sho=lambda x,y_:(lambda h_:h_[0]+Vector((0,0,.02)) if h_[0] else Vector((x,y_,ZN)))(worn[0].ray_cast(Vector((x,y_,2)),Vector((0,0,-1))))
GQ=GP.copy();c1=GP+Vector((.034,-.004,-.030));c2=sho(.082,NC.y+.030);c3=sho(.102,NC.y-.030);c4=way_to(.100,ZN-.135);c5=way_to(.092,ZN-.225);c6=way_to(.088,ZN-.315);c7=way_to(.086,ZN-.40)
sets=[braid('braid',worn,[GQ,c1,c2,c3,c4,c5,c6,c7],.57),braid('braid2',worn+[tree('scarf')],[GQ,c1,c2,c3,c4,c5,c6,c7],.57)];log('braids',[round(x[5],2) for x in sets])
# ---------- the skeleton: the braid gets four bones of its own, on her chest
bpy.context.view_layer.objects.active=rig
for o in bpy.context.selected_objects:o.select_set(False)
rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT');E_=rig.data.edit_bones;pts,acc,L_=sets[0][3:];prev=E_['spine01'];cuts=[.12,.23,.34,.45,L_]
for i in range(4):
    e=E_.new(f'braid{i+1}');e.head=pts[int(np.searchsorted(acc,cuts[i]))];e.tail=pts[min(int(np.searchsorted(acc,cuts[i+1])),len(pts)-1)];e.parent=prev;prev=e
TB=[M_+5,M_+12,M_+19,M_+26,len(SP)-1];prev=E_['spine01']    # and so does the end of her scarf
for i in range(4):e=E_.new(f'scarf{i+1}');e.head=SP[TB[i]];e.tail=SP[TB[i+1]];e.parent=prev;prev=e
bpy.ops.object.mode_set(mode='OBJECT');B={x.name:x for x in rig.data.bones}
def by_length(o,sv,L):
    names=['head']+[f'braid{i+1}' for i in range(4)];mid=[0,.15,.27,.38,.49]
    for n_ in names:o.vertex_groups.new(name=n_)
    for i,s in enumerate(sv):
        s=s*L_/L;k=min(max(int(np.searchsorted(mid,s))-1,0),3);t=float(S(mid[k],mid[k+1],s))
        for n_,w in((names[k],1-t),(names[k+1],t)):
            if w>.001:o.vertex_groups[n_].add([i],w,'REPLACE')
for st in sets:
    for o,sv in st[:3]:by_length(o,sv,st[5])
for n_ in('spine01','neck01','scarf1','scarf2','scarf3','scarf4'):scarf.vertex_groups.new(name=n_)
for i in range(len(scarf.data.vertices)):
    row=i//41;names=['spine01','scarf1','scarf2','scarf3','scarf4'];mid=[M_,M_+8,M_+15.5,M_+22.5,M_+29.5];k=min(max(int(np.searchsorted(mid,row))-1,0),3);t=float(S(mid[k],mid[k+1],row));nk_=.28*(1-float(S(M_-6,M_+4,row)))
    for n_,w in((names[k],1-t-nk_),(names[k+1],t),('neck01',nk_)):
        if w>.001:scarf.vertex_groups[n_].add([i],w,'REPLACE')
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
follow(hairO,hair.src,head,True)
for n in('brows','lashes'):
    o=O[n];o.vertex_groups.clear();follow(o,[v.co.copy() for v in o.data.vertices],head,True)
head.name='face'
for o in O:
    if o.type=='MESH':
        o.parent=rig
        if not any(m.type=='ARMATURE' for m in o.modifiers):o.modifiers.new('a','ARMATURE').object=rig
        o.data.materials.clear();o.data.materials.append(bpy.data.materials.new(o.name));o.data.name=o.name
# ---------- standing, her arms down
rig.data.pose_position='POSE';bpy.ops.object.mode_set(mode='POSE');PB=rig.pose.bones
def aim(name,end,d):
    bpy.context.view_layer.update();p=PB[name];h=p.head.copy();cur=(PB[end].tail-h).normalized();q=cur.rotation_difference(Vector(d).normalized());p.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@p.matrix;bpy.context.view_layer.update()
for s,k in(('L',1),('R',-1)):
    aim('upperarm01.'+s,'upperarm02.'+s,(k*.24,.04,-1));aim('lowerarm01.'+s,'lowerarm02.'+s,(k*.10,-.26,-1));aim('wrist.'+s,'wrist.'+s,(k*.02,-.18,-1))
    for f_ in range(2,6):
        for j in(1,2,3):
            n_=f'finger{f_}-{j}.{s}'
            if n_ in PB:PB[n_].matrix=PB[n_].matrix@Matrix.Rotation(dg(9+f_*2),4,'X');bpy.context.view_layer.update()
for s,k in(('L',1),('R',-1)):
    f_=PB['foot.'+s].matrix.to_3x3();aim('upperleg01.'+s,'upperleg02.'+s,(k*.015,-.03 if k>0 else .02,-1));aim('lowerleg01.'+s,'lowerleg02.'+s,(k*.02,.07 if k>0 else .05,-1));p_=PB['foot.'+s];h_=p_.head.copy();p_.matrix=Matrix.Translation(h_)@f_.to_4x4();bpy.context.view_layer.update()
bpy.ops.object.mode_set(mode='OBJECT')
low=min((o.matrix_world@v.co).z for o in [O['boots'].evaluated_get(bpy.context.evaluated_depsgraph_get())] for v in o.data.vertices);log('soles at',low);PB['root'].matrix=Matrix.Translation((0,0,-low))@PB['root'].matrix;bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=D+'/out/ines2.blend')
bpy.ops.export_scene.gltf(filepath=OUT+'/ines.glb',export_format='GLB',export_yup=True,export_skins=True,export_morph=True,export_morph_normal=False,export_animations=False,export_materials='PLACEHOLDER',export_rest_position_armature=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_tangents=False)
import shutil
for p,n in(('pants01_cc0/clothes/cortu_cargo_pants/cargo_pants_diff.png','pants_color.png'),('pants01_cc0/clothes/cortu_cargo_pants/cargo_pants_norm.png','pants_normal.png'),('shoes03_ccby/clothes/mindfront_shoes_biker_boots_female/Shoes_Biker_Boots.png','boots_color.png'),('shoes03_ccby/clothes/mindfront_shoes_biker_boots_female/Shoes_Biker_Boots_NRM.png','boots_normal.png'),('shirts02_ccby/clothes/mindfront_knitted_sweater_01/Knitted_Sweater_01.png','sweater_color.png'),('shirts02_ccby/clothes/mindfront_knitted_sweater_01/Knitted_Sweater_01_NRM.png','sweater_normal.png'),('makehuman_system_assets_cc0/eyelashes/eyelashes02/eyelashes02.png','lashes_color.png')):shutil.copy(D+'/data/'+p,OUT+'/'+n)
EY=load(D+'/data/makehuman_system_assets_cc0/eyes/materials/brown_eye.png');k=S(.16,.28,EY[...,0]-EY[...,2])*S(.75,.5,EY[...,0]);g_=EY[...,:3].mean(-1,keepdims=True);EY[...,:3]=EY[...,:3]*(1-k[...,None])+g_*np.array([1.45,.98,.60])*1.25*k[...,None];save('eyes_color.png',EY,True)
log('done',{o.name:sum(len(p.vertices)-2 for p in o.data.polygons) for o in O if o.type=='MESH'})
