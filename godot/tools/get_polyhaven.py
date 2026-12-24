import json,os,sys,hashlib,urllib.request as u
from concurrent.futures import ThreadPoolExecutor as T
def rd(url):
    return u.urlopen(u.Request(url,headers={'User-Agent':'asset-browser/1.0'}),timeout=60).read()
out=sys.argv[1]; jobs=[]; m=json.load(open('models.json'))
def files(n): return n,json.loads(rd('https://api.polyhaven.com/files/'+n))
M=dict(a.split(':') for a in sys.argv[2].split(','));X=dict(a.split(':') for a in sys.argv[3].split(','));H=dict(a.split(':') for a in sys.argv[4].split(','))
with T(8) as ex:
    F=dict(ex.map(files,[*M,*X,*H]))
def safe(p):
    q=os.path.normpath(os.path.join(out,p)); assert q.startswith(out+os.sep); return q
def add(p,f):
    assert f['url'].startswith('https://dl.polyhaven.org/'); jobs.append((safe(p),f))
for n,r in M.items():
    g=F[n]['gltf'][r]['gltf']; add(f'models/{n}/{n}.gltf',g)
    for p,f in g['include'].items(): add(f'models/{n}/{p}',f)
for n,r in X.items():
    for k in F[n]:
        if k in('Diffuse','nor_gl','arm','Displacement'):
            v=F[n][k].get(r,{}); 
            if 'jpg' in v: add(f'textures/{n}/{n}_{k.lower()}.jpg',v['jpg'])
for n,r in H.items(): add(f'sky/{n}.hdr',F[n]['hdri'][r]['hdr'])
def dl(j):
    p,f=j
    if not os.path.exists(p):
        os.makedirs(os.path.dirname(p),exist_ok=True); b=rd(f['url']); assert hashlib.md5(b).hexdigest()==f['md5'],p; open(p,'wb').write(b)
    return f['size']
with T(8) as ex: s=sum(ex.map(dl,jobs))
print(len(jobs),'files',s//1000000,'MB')
for n in M: print(n,'polys',m[n].get('polycount'),'dims mm',m[n].get('dimensions'))
