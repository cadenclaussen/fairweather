"""Makes lighter copies of the trees: replace individual needles with sprays rooted in scanned branches.
   python3 -I tools/lighter_trees.py fir_big     (run once per tree)"""
import json,sys,array,random,os,math
n=sys.argv[1];D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','models',n)
g=json.load(open(f'{D}/{n}.gltf'));raw=open(f'{D}/{n}.bin','rb').read()
SZ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4};TY={5126:'f',5125:'I',5123:'H',5121:'B'}
def rd(i):
    a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];k=SZ[a['type']];t=TY[a['componentType']];w=array.array(t).itemsize*k
    assert v.get('byteStride',w)==w;o=v.get('byteOffset',0)+a.get('byteOffset',0);r=array.array(t);r.frombytes(raw[o:o+a['count']*w]);return r,k
def sprays(out, indices, limbs, tag):
    # Sample actual branch vertices, never isolated needles in midair.
    # Keep the same main sprays as the camera approaches, then add finer forks.
    big = n == 'fir_big'
    for number, limb in enumerate(limbs):
        if not big and number == 0:  # main stem on the two saplings
            continue
        rng = random.Random(317 + number)
        root = min(limb, key=lambda p: p[0]**2 + p[2]**2)
        end = max(limb, key=lambda p: math.dist(p, root))
        length = math.dist(root, end)
        if length < .15 or (big and end[1] < 6.65):
            continue
        yaw = math.atan2(end[2]-root[2], end[0]-root[0])
        tiers = [(.26, .86)]
        if tag != '_far':
            tiers.append((.19, .54))
        if tag == '_mid':
            tiers.append((.12, .34))
        for tier, (spacing, size) in enumerate(tiers):
            count = max(2, math.ceil(length / spacing))
            for j in range(count):
                f = (j + rng.uniform(.25, .85)) / count
                a = min(limb, key=lambda p: abs(math.dist(p, root) - length*f))
                angle = yaw + (-1 if (j+tier)%2 else 1)*rng.uniform(.52, 1.32)
                if j == count - 1:
                    angle = yaw
                    a = end
                tilt = rng.uniform(-.49, .15) + (.52 if length < .46 else 0)
                side = rng.uniform(-1.1, 1.1)
                s = size * rng.uniform(.81, 1.09) * min(1, .53 + length*.64)
                dx, dz = math.cos(angle), math.sin(angle)
                forward = (dx*math.cos(tilt), math.sin(tilt), dz*math.cos(tilt))
                across = (-dz*math.cos(side)-dx*math.sin(tilt)*math.sin(side),
                          math.cos(tilt)*math.sin(side),
                          dx*math.cos(side)-dz*math.sin(tilt)*math.sin(side))
                base = len(out['POSITION'])//3
                for v in (0, .55, 1):
                    for u in (0, 1):
                        p = [a[k]+s*(forward[k]*v + across[k]*(u-.5)*.83) for k in range(3)]
                        p[1] += s*.12*math.sin(v*math.pi)
                        out['POSITION'].extend(p)
                        out['NORMAL'].extend((dx*.6,.8,dz*.6))
                        out['TEXCOORD_0'].extend((u,1-v))
                indices.extend(base+i for i in (0,1,2,2,1,3,2,3,4,4,3,5))

def build(tag,cell,share):
    limbs=[];b=bytearray();bv=[];ac=[];pr=[];P=g['meshes'][0]['primitives'];tot=sum(g['accessors'][q['indices']]['count']//3 for q in P);rep=[]
    for q in P:
        idx,_=rd(q['indices']);at={k:rd(a) for k,a in q['attributes'].items() if k in('POSITION','NORMAL','TEXCOORD_0')};pos=at['POSITION'][0];N=len(pos)//3
        name=g['materials'][q['material']]['name']
        if 'trunk' in name:   # one solid piece: merge vertices that share a cell
            rep_={};mp=[0]*N
            for i in range(N):mp[i]=rep_.setdefault((round(pos[3*i]/cell),round(pos[3*i+1]/(cell*3)),round(pos[3*i+2]/cell)),i)
            idx=array.array('I',[mp[i] for t in range(0,len(idx),3) if len({mp[idx[t]],mp[idx[t+1]],mp[idx[t+2]]})==3 for i in(idx[t],idx[t+1],idx[t+2])])
        T=len(idx)//3
        oi=array.array('I')
        out={k:array.array('f') for k in at}
        if 'twig' in name:
            sprays(out,oi,limbs,tag)
        else:
            # vertices at the same place belong together, even where the texture has a seam
            key={};par=list(range(N))
            for i in range(N):
                j=key.setdefault((pos[3*i],pos[3*i+1],pos[3*i+2]),i)
                par[i]=j
            def f(x):
                while par[x]!=x:par[x]=par[par[x]];x=par[x]
                return x
            for t in range(0,len(idx),3):
                a,c,d=f(idx[t]),f(idx[t+1]),f(idx[t+2]);par[c]=a
                par[f(d)]=a
            comp={}
            for t in range(0,len(idx),3):comp.setdefault(f(idx[t]),[]).append(t)
            L=sorted(comp.values(),key=len,reverse=True)
            keep = 1.0 if name.endswith('_branches') else share
            for c in L[:max(1,int(len(L)*keep))]:
                vs=sorted({idx[t+e] for t in c for e in (0,1,2)})
                if q is P[0]:
                    limbs.append([tuple(pos[3*i:3*i+3]) for i in vs])
                new={}
                for i in vs:
                    new[i]=len(out['POSITION'])//3
                    for attr,(values,width) in at.items():
                        out[attr].extend(values[width*i:width*(i+1)])
                for t in c:
                    oi.extend(new[idx[t+e]] for e in (0,1,2))
        A={}
        def put(r,ty,ct,tg,mm=False):
            o=len(b);b.extend(r.tobytes());bv.append({'buffer':0,'byteOffset':o,'byteLength':len(b)-o,'target':tg});k=SZ[ty];x={'bufferView':len(bv)-1,'componentType':ct,'count':len(r)//k,'type':ty}
            if mm:x['min']=[min(r[e::3])for e in range(3)];x['max']=[max(r[e::3])for e in range(3)]
            ac.append(x);return len(ac)-1
        for nme in out:A[nme]=put(out[nme],{'TEXCOORD_0':'VEC2'}.get(nme,'VEC3'),5126,34962,nme=='POSITION')
        pr.append({'attributes':A,'indices':put(oi,'SCALAR',5125,34963),'material':q['material']});rep.append(f"{g['materials'][q['material']]['name']}: {T} -> {len(oi)//3}")
    h={k:g[k] for k in('asset','materials','textures','images','samplers')if k in g};h.update(scene=0,scenes=[{'nodes':[0]}],nodes=[{'name':n+tag,'mesh':0}],meshes=[{'name':n+tag,'primitives':pr}],accessors=ac,bufferViews=bv,buffers=[{'uri':n+tag+'.bin','byteLength':len(b)}])
    open(f'{D}/{n}{tag}.bin','wb').write(b);json.dump(h,open(f'{D}/{n}{tag}.gltf','w'));print(n+tag,rep)
build('_mid',.05,1)
build('_low',.085,.70)
# A 30 cm cell collapsed the mature fir's entire lower trunk into a line.
build('_far',.085,.20)
