"""Writes Viktor's note: both sides of a page out of a notebook, 130 x 190 mm, folded once 85 mm from its lower edge, in pencil.
   python tools/viktor/note.py      (from godot/, needs pillow and numpy; the hand is Caveat, assets/fonts) -> assets/made/note.png, note_back.png"""
import numpy as np, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
W,H=1300,1900; FOLD=1050 # a tenth of a millimetre to a pixel
LINES=['Ines,','','I was up here when they came. I ran,','but I was too late for the others.','You weren\'t with them, so I know','you got away.','',
 'From here I can see the whole valley.','If you light a fire, I\'ll find you.','','It\'s cold, but you should see','this morning.','',
 'Keep the bench. It\'s yours now.','','Viktor']
rng=np.random.default_rng(4); random.seed(4)
def cloud(n,seed):
    r=np.random.default_rng(seed); a=np.zeros((H,W))
    for k in range(4):
        s=n*2**k; g=r.random((int(H/W*s)+3,s+3)); a+=np.asarray(Image.fromarray((g*255).astype('uint8')).resize((W,H),Image.BICUBIC),float)/255/2**k
    return a/a.mean()
def page(seed,ruled):
    p=np.ones((H,W,3))*np.array([.88,.865,.80])
    p*=(.90+.10*cloud(5,seed))[...,None]; p*=1+rng.normal(0,.013,(H,W))[...,None]
    y,x=np.mgrid[0:H,0:W]
    if ruled:
        for k in range(16): p[250+k*98:252+k*98]*=np.array([.86,.91,.97])
    edge=np.minimum(np.minimum(x,W-x),np.minimum(y,H-y)); p*=(1-.20*np.exp(-edge/28.))[...,None] # worn and damp at the edges
    st=np.clip((cloud(3,seed+9)-1.16)*3,0,1); p*=1-st[...,None]*np.array([.05,.065,.09])
    f=np.exp(-((y-FOLD+(6*np.sin(x/90.)))/3.2)**2); p*=1-.22*f[...,None]; p+=.05*np.exp(-((y-FOLD-9)/5.)**2)[...,None]
    return p
def write(p,lines,size,x0,y0,step,wander):
    ink=Image.new('L',(W,H),0)
    for k,l in enumerate(lines):
        x=x0+random.uniform(-8,8); 
        if l=='Viktor': x=830
        base=y0+k*step
        for i,word in enumerate(l.split(' ')):
            f=ImageFont.truetype('assets/fonts/Caveat.ttf',int(size*random.uniform(.97,1.03)))
            try: f.set_variation_by_axes([random.uniform(480,560)])
            except Exception: pass
            t=Image.new('L',(900,240),0); ImageDraw.Draw(t).text((40,150),word,font=f,fill=255,anchor='ls')
            t=t.rotate(random.uniform(-1.6,1.6),center=(40,150),resample=Image.BICUBIC)
            ink.paste(255,(int(x)-40,int(base+random.uniform(-wander,wander))-150),t); x+=f.getlength(word)+size*.23
    # his gloves and the cold: the lines shake a little
    a=np.asarray(ink,float)/255; y,x=np.mgrid[0:H,0:W]
    dx=(np.sin(y/11.)+np.sin(x/17.+y/23.))*1.0; dy=(np.sin(x/9.)+np.sin(x/31.))*.9
    a=a[np.clip((y+dy).astype(int),0,H-1),np.clip((x+dx).astype(int),0,W-1)]
    a=np.asarray(Image.fromarray((a*255).astype('uint8')).filter(ImageFilter.GaussianBlur(.8)),float)/255
    a*=np.clip(.80+.55*(rng.random((H,W))-.35),0,1)*np.clip(.72+.35*cloud(9,77),0,1) # pencil catches on the paper
    return p*(1-a[...,None]*.80)+np.array([.10,.10,.115])*a[...,None]*.80
front=write(page(1,True),LINES,87,125,340,98,3)
back=page(2,False)
# on the back of the shorter part, so that it stands upright when the page is folded: that part is turned over about the fold
name=write(np.ones((H,W,3)),['Ines'],250,430,520,0,0)      # drawn upright in the upper part, 85 mm high
flap=name[:850][:, :]                                       # rows from its top edge down to the fold
shade=np.ones((H,W,3)); shade[FOLD:FOLD+850]=flap[::-1][:, ::-1] # as seen from behind, unfolded, it stands on its head
back=back*shade
for n,p in(('note',front),('note_back',back)): Image.fromarray((np.clip(p,0,1)*255).astype('uint8')).save(f'assets/made/{n}.png')
