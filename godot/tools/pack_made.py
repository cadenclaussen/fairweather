import json,re,base64,struct,sys,os
G=sys.argv[1];A=sys.argv[2]
s=open('exp.txt').read();m=re.search(r'<pre id="out">(.*?)</pre>',s,re.S)
if not m: print(s[-1500:]);sys.exit(1)
d=json.loads(m[1])
def glb(path,ms):
    b=bytearray();bv=[];ac=[];me=[];no=[];mt=[]
    def put(raw,t):
        while len(b)%4:b.append(0)
        bv.append({'buffer':0,'byteOffset':len(b),'byteLength':len(raw),'target':t});b.extend(raw);return len(bv)-1
    for k,o in enumerate(ms):
        P=base64.b64decode(o['p']);N=o['count'];f=struct.unpack(f'<{N*3}f',P);at={}
        ac.append({'bufferView':put(P,34962),'componentType':5126,'count':N,'type':'VEC3','min':[min(f[i::3]) for i in range(3)],'max':[max(f[i::3]) for i in range(3)]});at['POSITION']=len(ac)-1
        ac.append({'bufferView':put(base64.b64decode(o['n']),34962),'componentType':5126,'count':N,'type':'VEC3'});at['NORMAL']=len(ac)-1
        if o['v']: ac.append({'bufferView':put(base64.b64decode(o['v']),34962),'componentType':5126,'count':N,'type':'VEC3'});at['COLOR_0']=len(ac)-1
        I=base64.b64decode(o['i']);ac.append({'bufferView':put(I,34963),'componentType':5125,'count':len(I)//4,'type':'SCALAR'})
        c=[(int(o['c'][i:i+2],16)/255)**2.2 for i in(1,3,5)]
        mt.append({'name':f'm{k:02d}','pbrMetallicRoughness':{'baseColorFactor':c+[1],'metallicFactor':0,'roughnessFactor':o['r']}})
        me.append({'name':f'part{k:02d}','primitives':[{'attributes':at,'indices':len(ac)-1,'material':k}]});no.append({'name':f'part{k:02d}','mesh':k})
        print(os.path.basename(path),k,o['c'],'colours' if o['v'] else '',len(I)//12,'tris')
    write(path,{'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':list(range(len(no)))}],'nodes':no,'meshes':me,'materials':mt,'accessors':ac,'bufferViews':bv},b)
def write(path,g,b):
    while len(b)%4:b.append(0)
    g['buffers']=[{'byteLength':len(b)}];j=json.dumps(g).encode();j+=b' '*(-len(j)%4)
    open(path,'wb').write(struct.pack('<4sIII4s',b'glTF',2,12+8+len(j)+8+len(b),len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b)
for n in('wreck','tomas_standin'): glb(f'{G}/assets/made/{n}.glb',d[n])
for n in('near','valley'): open(f'{G}/assets/made/{n}.bin','wb').write(base64.b64decode(d[n]))
# one tree out of each big file
def cut(src,node,dst):
    p=f'{A}/models/{src}/{src}.gltf';g=json.load(open(p));raw=open(f"{A}/models/{src}/{g['buffers'][0]['uri']}",'rb');n=next(x for x in g['nodes'] if x['name']==node);n.pop('translation',None)
    M=g['meshes'][n['mesh']];use=sorted({a for q in M['primitives'] for a in[*q['attributes'].values(),q['indices']]});b=bytearray();bv=[];ac=[];mp={}
    for a in use:
        x=g['accessors'][a];v=g['bufferViews'][x['bufferView']];raw.seek(v.get('byteOffset',0));
        while len(b)%4:b.append(0)
        o=len(b);b.extend(raw.read(v['byteLength']));nv={k:w for k,w in v.items()if k!='byteOffset'};nv['byteOffset']=o;bv.append(nv);x=dict(x);x['bufferView']=len(bv)-1;mp[a]=len(ac);ac.append(x)
    for q in M['primitives']:q['attributes']={k:mp[a]for k,a in q['attributes'].items()};q['indices']=mp[q['indices']]
    n['mesh']=0;os.makedirs(f'{G}/assets/models/{dst}',exist_ok=True);D=f'{G}/assets/models/{dst}'
    h={k:g[k]for k in('asset','materials','textures','images','samplers','extensionsUsed')if k in g};h.update(scene=0,scenes=[{'nodes':[0]}],nodes=[n],meshes=[M],accessors=ac,bufferViews=bv,buffers=[{'uri':dst+'.bin','byteLength':len(b)}])
    for im in g.get('images',[]):
        os.makedirs(os.path.dirname(f"{D}/{im['uri']}"),exist_ok=True);open(f"{D}/{im['uri']}",'wb').write(open(f"{A}/models/{src}/{im['uri']}",'rb').read())
    open(f'{D}/{dst}.bin','wb').write(b);json.dump(h,open(f'{D}/{dst}.gltf','w'));print(dst,len(b)//1000000,'MB')
cut('fir_tree_01','fir_tree_01_c_LOD0','fir_big');cut('fir_sapling_medium','fir_sapling_medium_b_LOD0','fir_mid');cut('fir_sapling_medium','fir_sapling_medium_c_LOD0','fir_small')
