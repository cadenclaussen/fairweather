"""Makes the birch pictures in assets/made/ from ambientCG's LeafSet007, drawn on a canvas by Chrome with no window.
   python3 -I tools/leaf_cards.py <folder with LeafSet007_1K-PNG_Color.png and _Opacity.png>"""
import base64,os,re,subprocess,sys,tempfile
src=sys.argv[1];out=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','made')
b=lambda k:'data:image/png;base64,'+base64.b64encode(open(f'{src}/LeafSet007_1K-PNG_{k}.png','rb').read()).decode()
page='''<body><script>
let s=11;const R=()=>(s=(s*16807)%2147483647)/2147483647, L=u=>new Promise(r=>{const i=new Image();i.onload=()=>r(i);i.src=u});
(async()=>{const c=await L("@C"),o=await L("@O"),n=1024,cv=(w,h)=>{const k=document.createElement('canvas');k.width=w;k.height=h;return k};
const a=cv(n,n),x=a.getContext('2d',{willReadFrequently:true});x.drawImage(o,0,0);const m=x.getImageData(0,0,n,n);x.drawImage(c,0,0);const p=x.getImageData(0,0,n,n);
const on=new Uint8Array(n*n);for(let i=0;i<n*n;i++){p.data[i*4+3]=m.data[i*4];on[i]=m.data[i*4]>128?1:0}x.putImageData(p,0,0);
// find each leaf
const box=[];for(let i=0;i<n*n;i++)if(on[i]==1){let q=[i],b=[n,n,0,0],z=0;on[i]=2;while(q.length){const j=q.pop(),X=j%n,Y=j/n|0;z++;b=[Math.min(b[0],X),Math.min(b[1],Y),Math.max(b[2],X),Math.max(b[3],Y)];for(const k of[j-1,j+1,j-n,j+n])if(on[k]==1){on[k]=2;q.push(k)}}if(z>4000)box.push(b)}
const leaf=(g,X,Y,ang,size)=>{const b=box[R()*box.length|0],w=b[2]-b[0],h=b[3]-b[1],k=size/w;g.save();g.translate(X,Y);g.rotate(ang);g.scale(k,k*(0.75+R()*.45));g.filter=`brightness(${.78+R()*.4}) saturate(${.85+R()*.25})`;g.drawImage(a,b[0],b[1],w,h,0,-h/2,w,h);g.restore()};
const t=cv(n,n),g=t.getContext('2d');g.lineCap='round';const twig=(X,Y,a,l,w,d)=>{const st=16;let pts=[];for(let i=0;i<st;i++){const X2=X+Math.cos(a)*l/st,Y2=Y+Math.sin(a)*l/st;g.strokeStyle='#3b2a20';g.lineWidth=w*(1-i/st*.7);g.beginPath();g.moveTo(X,Y);g.lineTo(X2,Y2);g.stroke();X=X2;Y=Y2;a+=(R()-.5)*.16;pts.push([X,Y,a])}
if(d)for(let i=2;i<st;i+=2)for(const e of[-1,1])twig(...pts[i].slice(0,2),pts[i][2]+e*(.55+R()*.4),l*(.42-.012*i)*(.8+R()*.4),w*.5,d-1);
else for(let i=1;i<st;i++)leaf(g,pts[i][0],pts[i][1],pts[i][2]+(i%2?1:-1)*(.4+R()*.9),62+R()*34)};
twig(n/2,n-8,-Math.PI/2,900,7,1);
const u=cv(256,256),v=u.getContext('2d');leaf(v,14,128,0,228);
document.body.innerHTML='';for(const[k,q]of[['birch_spray',t],['birch_leaf',u]]){const e=document.createElement('pre');e.textContent=k+'='+q.toDataURL('image/png')+';';document.body.append(e)}
})()</script>'''.replace('@C',b('Color')).replace('@O',b('Opacity'))
with tempfile.TemporaryDirectory() as d:
    open(d+'/p.html','w').write(page)
    r=subprocess.Popen(['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome','--headless=new',f'--user-data-dir={d}/c','--virtual-time-budget=20000','--dump-dom',f'file://{d}/p.html'],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,text=True)
    try:t=r.communicate(timeout=60)[0]
    except subprocess.TimeoutExpired:r.kill();t=r.communicate()[0]
for k,v in re.findall(r'(birch_\w+)=data:image/png;base64,([^;]+);',t):
    open(f'{out}/{k}.png','wb').write(base64.b64decode(v));print(k,len(v))
