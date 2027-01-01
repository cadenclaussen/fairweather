"""Draws what lies in the weather station (scripts/station.gd, scripts/pad.gd): the four pages of Ines's pad (the sheets are papers.py).
   python tools/station/pages.py      (from godot/, needs pillow and numpy; her hand is Caveat, assets/fonts)
   -> assets/made/pad_1.png to pad_4.png (100 x 150 mm)"""
import numpy as np, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
W,H=1000,1500 # a tenth of a millimetre to a pixel
PAGES=[
 ['14 September','','The water is turning blue. It','starts at the river, and each','week it reaches further.','','Every fish in my net today','was dead. All of them.','','Something is in the water.'],
 ['29 September','','I followed the river up.','There\'s a mine. It isn\'t on any','map. They wash everything','straight into the water.','','I\'ve asked for a proper test','kit. It has to come by air.','','With that I can prove it.'],
 ['8 October','','Two men have a tent across','the lake. They watch us.','','','','','Viktor has found a dry cave.','You can see the whole valley','from it, and nobody sees you.'],
 ['11 October','','They know I was up there.','','If they come, I\'ll hide in','Viktor\'s cave. Nobody would','ever think to look there. It is','']]
rng=np.random.default_rng(6); random.seed(6)
def cloud(w,h,n,seed):
    r=np.random.default_rng(seed); a=np.zeros((h,w))
    for k in range(4):
        s=n*2**k; g=r.random((int(h/w*s)+3,s+3)); a+=np.asarray(Image.fromarray((g*255).astype('uint8')).resize((w,h),Image.BICUBIC),float)/255/2**k
    return a/a.mean()
def paper(w,h,seed,lines=0,first=0,step=0):
    p=np.ones((h,w,3))*np.array([.90,.885,.83]); p*=(.92+.08*cloud(w,h,5,seed))[...,None]; p*=1+rng.normal(0,.012,(h,w))[...,None]
    for k in range(lines): p[first+k*step:first+2+k*step]*=np.array([.84,.90,.97])
    y,x=np.mgrid[0:h,0:w]; e=np.minimum(np.minimum(x,w-x),np.minimum(y,h-y)); p*=(1-.16*np.exp(-e/24.))[...,None]
    st=np.clip((cloud(w,h,3,seed+9)-1.18)*3,0,1); return p*(1-st[...,None]*np.array([.05,.065,.09]))
def font(size):
    f=ImageFont.truetype('assets/fonts/Caveat.ttf',int(size))
    try: f.set_variation_by_axes([540])
    except Exception: pass
    return f
def ink(p,im,colour,much=.86):
    h,w=p.shape[:2]; a=np.asarray(im.filter(ImageFilter.GaussianBlur(.7)),float)/255; a*=np.clip(.86+.3*(cloud(w,h,9,77)-1),0,1)
    return p*(1-a[...,None]*much)+np.array(colour)*a[...,None]*much
def write(im,lines,size,x0,y0,step):
    d=ImageDraw.Draw(im)
    for k,l in enumerate(lines):
        x=x0+random.uniform(-6,6)
        for word in l.split(' '):
            f=font(size*random.uniform(.97,1.03)); t=Image.new('L',(620,240),0); ImageDraw.Draw(t).text((40,150),word,font=f,fill=255,anchor='ls')
            t=t.rotate(random.uniform(-1.3,1.3),center=(40,150),resample=Image.BICUBIC); im.paste(255,(int(x)-40,int(y0+k*step+random.uniform(-3,3))-150),t); x+=f.getlength(word)+size*.22
PEN=(.045,.075,.20)
for n,lines in enumerate(PAGES):
    p=paper(W,H,20+n,12,262,100); im=Image.new('L',(W,H),0); write(im,lines,88,78,250,100)
    d=ImageDraw.Draw(im)
    a=np.ones((H,W))
    for k in range(14): # the holes of the wire at the top
        y,x=np.mgrid[0:H,0:W]; a[((x-70-k*66)**2+(y-42)**2)<15**2]=0
    if n==2: # what she sees from her desk: the far shore, the tent and the two men
        def li(q,w=6,f=235):
            o=[]
            for (ax,ay),(bx,by) in zip(q,q[1:]):
                m=max(2,int(np.hypot(bx-ax,by-ay)/16)); o+=[(ax+(bx-ax)*k/m+random.uniform(-1.6,1.6),ay+(by-ay)*k/m+random.uniform(-1.6,1.6)) for k in range(m)]
            d.line(o+[q[-1]],fill=f,width=w,joint='curve')
        li([(70,800),(200,690),(270,735),(380,620),(470,720),(560,660),(700,780),(800,705),(930,800)],5,150); li([(60,952),(300,937),(620,944),(940,932)],6)
        for x in (620,735):
            d.ellipse([x-15,797,x+15,829],outline=240,width=6); li([(x,830),(x-2,882)],8); li([(x-2,882),(x-16,936)]); li([(x-2,882),(x+14,936)]); li([(x-26,882),(x+34,828)],7); li([(x,844),(x+18,844)],5)
        li([(300,932),(390,802),(480,930)]); li([(390,802),(440,788),(545,917),(480,930)]); li([(372,931),(390,852),(408,931)],5)
        for k in range(9): li([(405+k*9,812+k*12),(445+k*10,800+k*12)],3,110)
    if n==3: # the lower part is torn off, all but three words
        write(im,['','','above their camp'],86,455,1010,100)
        # a diagonal tear: what stood between is gone
        x=np.arange(W); r=np.random.default_rng(3)
        rough=np.interp(x,np.linspace(0,W,70),np.cumsum(r.normal(0,5.5,70)))+np.interp(x,np.linspace(0,W,300),r.normal(0,3.0,300))
        edge=np.where(x<350,1000+x*.10,1035+np.clip((x-350)/80.,0,1)*275)+rough-rough.mean()
        y=np.arange(H)[:,None]; torn=edge[None,:]
        a[y>torn]=0
        p=np.where(((y>torn-11)&(y<=torn))[...,None],np.array([.97,.965,.94]),p) # the white fibres
    p=ink(p,im,PEN)
    Image.fromarray((np.clip(np.dstack([p,a]),0,1)*255).astype('uint8'),'RGBA').save(f'assets/made/pad_{n+1}.png')
