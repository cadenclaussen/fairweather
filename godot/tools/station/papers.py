"""Draws every paper in the weather station (scripts/station.gd), each only once: fifteen sheets, the survey map on the wall, the rota on the
blackboard, and the small labels.   python tools/station/papers.py  (from godot/, needs pillow, numpy and scipy)
   -> assets/made/station_papers.jpg (5 x 3 sheets), station_map.png, station_rota.jpg, station_labels.png
Five people write here, each in a hand of their own: Ines Caveat, Marta Cedarville, Elias Reenie Beanie, Jonas Patrick Hand, Viktor Covered By Your
Grace. Printed forms are Barlow Condensed and a typewriter (tools/station/fonts, all from Google Fonts, open licences).
The story they tell must agree with docs/story.md and docs/exploring.md: it all stops on the morning of 12 October."""
import math, random, re, json
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage as nd
F='tools/station/fonts/'
HAND={'I':'assets/fonts/Caveat.ttf','M':F+'Cedarville-Cursive.ttf','E':F+'ReenieBeanie.ttf','J':F+'PatrickHand-Regular.ttf','V':F+'CoveredByYourGrace.ttf','P':F+'BarlowCondensed-Medium.ttf','B':F+'BarlowCondensed-SemiBold.ttf','T':F+'SpecialElite-Regular.ttf','C':F+'RockSalt-Regular.ttf','K':F+'PermanentMarker-Regular.ttf'}
SIZE={'I':1.0,'M':.80,'E':1.16,'J':.86,'V':1.0,'P':.9,'B':.9,'T':.74,'C':.6,'K':.8}
INK={'I':(.05,.09,.26),'M':(.07,.07,.09),'E':(.20,.17,.15),'J':(.03,.13,.17),'V':(.17,.17,.18),'P':(.16,.20,.20),'B':(.13,.18,.18),'T':(.10,.10,.11)}
BLUE=(.06,.30,.62)
rng=np.random.default_rng(12); random.seed(12)
fonts={}
def font(h,s):
    k=(h,int(s*SIZE[h]))
    if k not in fonts:
        fonts[k]=ImageFont.truetype(HAND[h],k[1])
        if h=='I':
            try: fonts[k].set_variation_by_axes([560])
            except Exception: pass
    return fonts[k]
def noise(h,w,n,seed,octs=4):
    r=np.random.default_rng(seed); a=np.zeros((h,w))
    for k in range(octs):
        s=n*2**k; g=r.random((int(h/w*s)+3,s+3)); a+=np.asarray(Image.fromarray((g*255).astype('uint8')).resize((w,h),Image.BICUBIC),float)/255/2**k
    return (a-a.mean())/a.std()
class Sheet:
    def __init__(s,w,h,seed,tone=(.90,.875,.80)):
        s.w,s.h,s.seed=w,h,seed; s.p=np.ones((h,w,3))*np.array(tone); s.p*=(1+.018*noise(h,w,4,seed)+.010*noise(h,w,60,seed+1,2))[...,None]
    def layer(s): return Layer(s)
    def ink(s,im,c,much=.9,rough=.10):
        a=np.asarray(im.filter(ImageFilter.GaussianBlur(.6)),float)/255; a*=np.clip(1-rough+rough*noise(s.h,s.w,12,s.seed+7),0,1.05)*much; a=np.clip(a,0,1)[...,None]; s.p=s.p*(1-a)+np.array(c)*a*(.9+.1*s.p)
    def age(s,folds=(),ring=None,stains=1,tape=()):
        h,w=s.h,s.w; y,x=np.mgrid[0:h,0:w].astype(float); e=np.minimum(np.minimum(x,w-x),np.minimum(y,h-y))+7*noise(h,w,14,s.seed+3)
        s.p*=(1-.20*np.exp(-np.clip(e,0,None)/20.))[...,None]*np.array([1,.99,.965])
        st=np.clip((noise(h,w,3,s.seed+9)-.9)*.8,0,1)*stains; s.p*=1-st[...,None]*np.array([.06,.09,.14])
        for ax,at in folds: # where it was folded: light on one side of the crease and dark on the other
            d=(x-at*w if ax=='x' else y-at*h)+2.5*noise(h,w,5,s.seed+20); s.p*=(1-.10*np.exp(-(d/3.0)**2)+.05*np.exp(-((d-6)/4.)**2)-.03*np.exp(-np.abs(d)/40.))[...,None]
        if ring: # a mug stood on it
            cx,cy,r=ring; d=np.hypot(x-cx,y-cy)-r+3*noise(h,w,8,s.seed+30); a=np.exp(-(d/5.)**2)*np.clip(.65+.4*noise(h,w,4,s.seed+31),0,1)+.10*(d<0)*np.exp(d/30.); s.p*=1-a[...,None]*np.array([.22,.34,.48])
        for cx,cy,an in tape:
            u=(x-cx)*math.cos(an)+(y-cy)*math.sin(an); v=-(x-cx)*math.sin(an)+(y-cy)*math.cos(an); m=((np.abs(u)<62)&(np.abs(v)<22))[...,None]; s.p=np.where(m,s.p*.5+np.array([.80,.72,.48])*.42,s.p)
        return s
class Layer:
    def __init__(s,sheet): s.s=sheet; s.im=Image.new('L',(sheet.w,sheet.h),0); s.d=ImageDraw.Draw(s.im)
    def done(s,c,much=.9): s.s.ink(s.im,c,much); s.im=Image.new('L',(s.s.w,s.s.h),0); s.d=ImageDraw.Draw(s.im)
    def text(s,x,y,t,h,size,fill=255,anchor='ls',turn=0.0):
        f=font(h,size)
        if h in 'PBT':
            if h=='T':
                for c in t: s.d.text((x,y+random.choice([0,0,0,1,-1])),c,font=f,fill=random.randint(200,255),anchor='ls'); x+=f.getlength('n')*1.02
                return x
            s.d.text((x,y),t,font=f,fill=fill,anchor=anchor); return x+f.getlength(t)
        if anchor!='ls': x-=f.getlength(t)*(.5 if anchor=='ms' else 1)
        for word in t.split(' '): # each word a little different, as a hand writes
            g=font(h,size*random.uniform(.96,1.04)); wd=int(g.getlength(word))+80; hi=int(size*2.4); q=Image.new('L',(wd,hi),0); ImageDraw.Draw(q).text((40,int(size*1.5)),word,font=g,fill=fill,anchor='ls')
            q=q.rotate(random.uniform(-1.4,1.4)-turn,center=(40,int(size*1.5)),resample=Image.BICUBIC); at=(int(x)-40,int(y+random.uniform(-2,2))-int(size*1.5)); s.im.paste(255,at,q) if fill==255 else s.im.paste(Image.new('L',q.size,255),at,q)
            x+=g.getlength(word)+size*.24; y+=math.tan(math.radians(turn))*(g.getlength(word)+size*.24)
        return x
    def line(s,pts,w=3,fill=255,wob=0.0):
        q=[]
        for a,b in zip(pts,pts[1:]):
            n=max(2,int(math.dist(a,b)/14)) if wob else 1
            for k in range(n): q.append((a[0]+(b[0]-a[0])*k/n+random.uniform(-wob,wob),a[1]+(b[1]-a[1])*k/n+random.uniform(-wob,wob)))
        q.append(pts[-1]); s.d.line(q,fill=fill,width=w,joint='curve')
W,H=819,1146
def head(l,title,no,sub=''):
    l.text(56,66,'MOUNTAIN WEATHER STATION','B',30); l.text(W-56,66,no,'P',26,anchor='rs'); l.d.line([(56,80),(W-56,80)],fill=255,width=3); l.text(56,122,title,'B',44)
    if sub: l.text(W-56,120,sub,'P',26,anchor='rs')
sheets=[]
# 1 and 2: the log. The second one stops
def log(month,days,seed,no):
    s=Sheet(W,H,seed); l=s.layer(); head(l,'DAILY LOG','FORM 3',month); xs=[56,112,196,280,364,466,560,626,763]; top,row=146,29
    for x in xs: l.d.line([(x,top),(x,top+row*32)],fill=170,width=2)
    for k in range(33): l.d.line([(56,top+k*row),(763,top+k*row)],fill=200 if k<2 else 110,width=2 if k<2 else 1)
    for x,t in zip(xs,['DAY','06 h','14 h','22 h','hPa','WIND','SKY','REMARKS']): l.text(x+6,top+22,t,'P',22)
    l.done(INK['P'],.75); who='JJEMJVJIMJEJ'; say={3:'first frost',7:'fog till ten',9:'geese, south',12:'fog till eleven',14:'fog. Dead fish',17:'hail',20:'fog',21:'fog',24:'first snow',26:'helicopter heard',28:'fog till noon'} if days==30 else {1:'fog',3:'fog till ten',4:'6 cm new snow',6:'2 men at the lake?',8:'fog',9:'fog till noon',10:'lake is bluer',11:'clear. No wind.'}
    p=812.;t=9. if days==30 else 1.
    for k in range(days):
        h=who[k%12]; y=top+(k+2)*row-7; p+=random.uniform(-6,6)-(p-808)*.15; t+=random.uniform(-1.6,1.3)-(t-(8-k*.25 if days==30 else 0))*.2; a=t-random.uniform(3,6); b=t+random.uniform(2,5); c=t-random.uniform(0,3)
        for x,v in zip(xs,[str(k+1),f'{a:.1f}',f'{b:.1f}',f'{c:.1f}',f'{p:.1f}',random.choice(['N','NW','W','SW','—'])+' '+str(random.randint(1,5)),'']): l.text(x+8,y,v,h,26)
        cx,cy=xs[6]+32,y-8; l.d.ellipse([cx-9,cy-9,cx+9,cy+9],outline=255,width=2); q=random.choice([0,0,90,180,360]); l.d.pieslice([cx-9,cy-9,cx+9,cy+9],-90,-90+q,fill=255) if q else None
        l.text(xs[7]+6,y,say.get(k+1,''),h,23); l.done(INK[h],.92)
    return s
sheets.append(log('SEPTEMBER',30,40,'142').age(folds=[('y',.5)],ring=(610,960,88)))
sheets.append(log('OCTOBER',11,41,'143').age(folds=[('y',.5)]))
# 3: the barograph's week. Its pen stops in the morning of the twelfth
s=Sheet(W,H,42,(.91,.89,.83)); l=s.layer(); head(l,'BAROGRAPH','CHART 41','6 – 12 OCTOBER'); x0,x1,y0,y1=80,760,190,1040
for k in range(7*6+1):
    x=x0+(x1-x0)*k/42; l.d.line([(x+14*math.sin(math.pi*v/20),y0+(y1-y0)*v/20) for v in range(21)],fill=230 if k%6==0 else 95,width=3 if k%6==0 else 1)
for k in range(41): l.d.line([(x0,y0+(y1-y0)*k/40),(x1,y0+(y1-y0)*k/40)],fill=210 if k%5==0 else 90,width=2 if k%5==0 else 1)
for k,t in enumerate(['MON','TUE','WED','THU','FRI','SAT','SUN']): l.text(x0+(x1-x0)*(k+.5)/7,180,t,'P',26,anchor='ms')
for k in range(0,9): l.text(x0-8,y0+(y1-y0)*k/8+8,str(840-k*10),'P',20,anchor='rs')
l.done((.62,.36,.28),.62); pts=[]
stop=6.30/7
for k in range(700):
    u=k/700
    if u>stop: break
    v=.44+.16*math.sin(u*5.2+.6)-.10*math.sin(u*13)+.02*math.sin(u*41)-.22*max(0,(u-.72))*1.2; x=x0+(x1-x0)*u; pts.append((x+14*math.sin(math.pi*v),y0+(y1-y0)*v+random.uniform(-.8,.8)))
l.line(pts,4); e=pts[-1]; l.line([e,(e[0]+3,e[1]+34),(e[0]+9,e[1]+250)],3); l.done((.10,.08,.34),.95)
l.text(250,1096,'Falling slowly. Change by Sunday night.','J',34); l.done(INK['J']); sheets.append(s.age(stains=.6))
# 4: a weather chart
s=Sheet(W,H,43,(.89,.885,.85)); l=s.layer(); head(l,'SURFACE CHART','FORM 9','11 OCT  18 h'); f=nd.gaussian_filter(np.random.default_rng(9).standard_normal((H,W)),150); f=(f-f.min())/(f.max()-f.min()); yy,xx=np.mgrid[0:H,0:W]; f+=.9*np.exp(-(((xx-250)/230.)**2+((yy-420)/210.)**2))-.9*np.exp(-(((xx-590)/210.)**2+((yy-820)/220.)**2)); z=f*13; g=np.hypot(*np.gradient(z)); m=np.clip(1.5-np.abs(z-np.round(z))/np.maximum(g,1e-4),0,1)*((yy>150)&(yy<1080)&(xx>50)&(xx<W-50)); coast=nd.gaussian_filter(np.random.default_rng(31).standard_normal((H,W)),60); coast/=coast.std(); gc=np.hypot(*np.gradient(coast)); mc=np.clip(1.8-np.abs(coast-.35)/np.maximum(gc,1e-5),0,1)*((yy>150)&(yy<1080)&(xx>50)&(xx<W-50))
s.ink(Image.fromarray((mc*255).astype('uint8')),(.35,.42,.36),.7); s.ink(Image.fromarray((m*255).astype('uint8')),(.14,.16,.22),.85); l.d.rectangle([50,150,W-50,1080],outline=255,width=3)
def front(pts,cold):
    l.line(pts,6)
    for a,b in zip(pts,pts[1:]):
        for u in (.25,.75):
            x,y=a[0]+(b[0]-a[0])*u,a[1]+(b[1]-a[1])*u; n=math.atan2(b[1]-a[1],b[0]-a[0])
            if cold: l.d.polygon([(x-15*math.cos(n),y-15*math.sin(n)),(x+15*math.cos(n),y+15*math.sin(n)),(x+24*math.sin(n),y-24*math.cos(n))],fill=255)
            else: l.d.pieslice([x-16,y-16,x+16,y+16],math.degrees(n)+180,math.degrees(n)+360,fill=255)
front([(590,800),(500,850),(420,930),(360,1030)],True); front([(590,800),(670,790),(735,830)],False); l.text(250,440,'H','B',110,anchor='ms'); l.text(590,760,'L','B',110,anchor='ms'); l.done((.12,.15,.24))
for x,y in [(130,260),(420,250),(640,330),(140,640),(380,620),(700,560),(180,900),(540,1000),(690,960)]:
    l.d.ellipse([x-8,y-8,x+8,y+8],outline=255,width=3); a=random.uniform(0,6.28); ex,ey=x+48*math.cos(a),y+48*math.sin(a); l.line([(x,y),(ex,ey)],3); l.line([(ex,ey),(ex+16*math.cos(a+1.9),ey+16*math.sin(a+1.9))],3); l.text(x-14,y-14,str(random.randint(-6,6)),'P',20,anchor='rs')
l.done((.12,.15,.24)); l.text(300,205,'big one behind this. A week?','J',38); l.line([(560,225),(590,300),(585,690)],3,wob=1.5); l.done(INK['J']); sheets.append(s.age(folds=[('y',.5),('x',.5)]))
# 5: what Ines measured in the water
s=Sheet(W,H,44); l=s.layer(); l.text(60,90,'WATER: nine places, same day','I',56); l.line([(60,104),(640,98)],4,wob=1); l.text(60,150,'5 October. Cold, clear. Viktor carried the bottles.','I',36); xs=[60,122,350,494,606,759]; top=190
for k in range(11): l.line([(60,top+k*62),(759,top+k*62)],3 if k<2 else 2,fill=210,wob=.6)
for x in xs: l.line([(x,top),(x,top+620)],2,fill=210,wob=.6)
for x,t in zip(xs,['','where','from river','salts','fish']): l.text(x+10,top+44,t,'I',36)
R=[('river mouth','10 m','2910','dead'),('first hole','90 m','2240','dead'),('white stones','160 m','1730','dead'),('Jonas\'s hole','240 m','1390','dead'),('the middle','330 m','980','2, slow'),('our side','390 m','720','3'),('the meadow','430 m','510','6'),('big crack','520 m','390','9'),('far shore','640 m','260','plenty')]
for k,r in enumerate(R):
    l.text(xs[0]+18,top+62*(k+2)-16,str(k+1),'I',42)
    for x,v in zip(xs[1:],r): l.text(x+10,top+62*(k+2)-16,v,'I',38)
l.text(60,900,'Should be about 40. Everywhere.','I',50); l.done(INK['I']); l.text(60,970,'The bluer it is, the worse it is.','I',60); l.line([(60,988),(655,980)],5,wob=1.2); l.line([(64,996),(640,990)],4,wob=1.2); l.text(60,1060,'It all comes out of the river.','I',50); l.done(BLUE); sheets.append(s.age(ring=(690,1030,84)))
# 6: a request, typed
s=Sheet(W,H,45,(.91,.90,.86)); l=s.layer(); head(l,'REQUEST FOR EQUIPMENT','FORM 12','No. 88'); l.done(INK['P'],.8)
for k,t in enumerate(['Date:   30 September','From:   Ines, water and ice','','Please send by the next helicopter:','','  1  test kit for water, in a case','     (lead, arsenic, mercury)','  6  sample bottles','','Reason:','','The lake is turning blue and the','fish are dying. I can measure that','something is in it. I cannot prove','what it is. With this kit I can.','','Please do not send it by post.','I want it in my own hands.']): l.text(64,190+k*40,t,'T',38)
l.done(INK['T'],.9); l.text(470,965,'Ines','I',84); l.line([(430,985),(740,978)],2,wob=.5); l.done(INK['I']); q=Image.new('L',(W,H),0); d=ImageDraw.Draw(q); d.rounded_rectangle([80,905,400,1040],14,outline=255,width=8); d.text((240,966),'GRANTED',font=font('B',76),fill=255,anchor='mm'); d.text((240,1016),'4 OCT',font=font('B',38),fill=255,anchor='mm'); q=q.rotate(7,center=(240,970),resample=Image.BICUBIC); q=Image.fromarray((np.asarray(q)*np.clip(.72+.35*noise(H,W,40,5),0,1)).astype('uint8')); s.ink(q,(.12,.32,.25),.8); sheets.append(s.age(folds=[('y',.34),('y',.67)]))
# 7: Elias's list for the kitchen, and what the others wrote on it
s=Sheet(W,H,46,(.86,.80,.64)); l=s.layer(); l.text(70,120,'KITCHEN','E',100); l.line([(70,136),(440,130)],5,wob=1.5); l.text(480,116,'(E. is in charge)','E',50)
for k,(t,n) in enumerate([('beans','41 tins'),('tomatoes','22'),('fish, tinned','ha ha'),('flour','2 sacks'),('rice','1½ sacks'),('onions','going soft'),('sugar','WHO?'),('coffee','3 tins left')]): l.text(80,225+k*72,t,'E',62); l.text(470,225+k*72,n,'E',62); l.line([(300 if k!=2 else 350,218+k*72),(455,216+k*72)],1,fill=130,wob=.5)
l.done(INK['E']); l.text(590,655,'me. Sorry. V.','V',38); l.done(INK['V']); l.text(90,800,'That is not coffee, Elias.','M',50); l.text(90,856,'It is a punishment.','M',50); l.done(INK['M']); l.text(150,930,'then make it yourself','E',66); l.done(INK['E']); l.text(90,1000,'Seconded. — J.','J',50); l.done(INK['J']); l.text(210,1072,'No lake water! Melt snow. I.','I',54); l.line([(210,1086),(700,1080)],4,wob=1); l.done(INK['I']); sheets.append(s.age(ring=(640,960,90),stains=2.2,tape=[(W/2,18,.03)]))
# 8: Viktor's sunrises
s=Sheet(W,H,47,(.89,.86,.77)); l=s.layer(); l.text(70,110,'SUNRISES','V',96); l.text(490,106,'from the ridge','V',52)
for k,(a,b,c) in enumerate([('1','7.32','red, then gold'),('2','7.34','cloud. Went anyway'),('3','7.35','fog on the whole lake'),('4','7.37','snow. Saw nothing. Good'),('5','7.39','Ines came too'),('6','7.40','smoke, across the lake'),('7','7.42','grey'),('8','7.44','fog like a floor of gold'),('9','7.45','fog again. Best one yet'),('10','7.47','built the bench'),('11','7.49','two men with long guns'),('12','7.51','')]):
    y=196+k*70; l.text(80,y,a,'V',52); l.text(180,y,b,'V',52); l.text(330,y,c,'V',52)
l.text(80,1080,'Marta says I am mad. She has never come up.','V',42); l.done(INK['V']); sheets.append(s.age(folds=[('x',.5),('y',.5)],stains=1.6))
# 9: why the fog comes: the clue for the trap
s=Sheet(W,H,48); l=s.layer(); l.text(60,96,'WHY THE FOG COMES','I',72); l.line([(60,112),(540,104)],4,wob=1)
ridge=[(50,330),(110,270),(160,300),(215,210),(262,280),(300,330),(350,420),(400,470),(440,486)]; r2=[(620,486),(660,460),(700,390),(730,330),(760,250),(785,300),(800,280)]; l.line(ridge,6,wob=1.5); l.line(r2,6,wob=1.5); l.line([(440,488),(620,488)],5)
for k in range(5):
    a=ridge[4+k//2]; l.line([(290+k*26,300+k*36),(330+k*24,352+k*32)],4); l.line([(330+k*24,352+k*32),(312+k*24,346+k*32)],4); l.line([(330+k*24,352+k*32),(330+k*24,334+k*32)],4)
for k in range(4): l.line([(742-k*26,310+k*38),(708-k*24,362+k*32)],4); l.line([(708-k*24,362+k*32),(726-k*24,356+k*32)],4); l.line([(708-k*24,362+k*32),(708-k*24,344+k*32)],4)
l.done(INK['I'])
for k in range(7): l.line([(400+(k%2)*16+x*12,478-k*11+5*math.sin(x*.9+k)) for x in range(20)],3,fill=190)
l.text(452,392,'fog','I',50); l.done(BLUE,.8); l.text(160,190,'cold air','I',40); l.text(600,230,'cold air','I',40); l.text(470,536,'the lake','I',40)
for k,t in enumerate(['1. A clear night. Stars.','2. No wind.','3. The sun comes up on the ice.','','Then it comes. Every time.','It stays till the sun is over the ridge.']): l.text(70,640+k*62,t,'I',54)
l.text(70,1050,'19 mornings out of 20','I',70); l.done(INK['I']); l.d.ellipse([40,984,640,1086],outline=255,width=5); l.done(BLUE); sheets.append(s.age())
# 10: the fish
s=Sheet(W,H,49,(.90,.88,.82)); l=s.layer(); l.text(60,96,'14 Sept. From my net. 11 of 11 dead.','I',50); top=[];low=[]
def body(u): return 128*math.sin(math.pi*min(1,u*.97+.03))**.62*(1-.44*u)+10*(u>.9)
for k in range(81):
    u=k/80; x=90+u*540; top.append((x,420-body(u)*.92)); low.append((x,420+body(u)))
l.line(top,5); l.line(low,5); l.line([(628,402),(740,316),(716,420),(744,520),(628,436)],5,wob=1); l.line([(292,310),(330,236),(420,262),(440,322)],4,wob=1)
for a in range(6): l.line([(310+a*22,300),(338+a*16,246+a*3)],2,fill=150)
for a in range(7): l.line([(650+a*3,410+a*3),(724-a*2,344+a*26)],2,fill=150)
l.line([(300,540),(340,600),(372,532)],4,wob=1); l.line([(470,508),(500,560),(530,490)],4,wob=1); l.d.arc([150,312,262,530],-75,75,fill=255,width=5); l.d.arc([170,330,250,510],-70,70,fill=160,width=3); l.d.ellipse([140,366,176,402],outline=255,width=4); l.d.ellipse([152,378,164,390],fill=255); l.line([(92,436),(140,444)],4)
for i in range(1100):
    u=random.uniform(.30,.97); v=random.uniform(-.92,.95); x=90+u*540; y=420+v*body(u); a=int(60+120*abs(v)**1.5); l.d.arc([x-9,y-8,x+9,y+8],-65,65,fill=a,width=2)
for i in range(150):
    u=random.uniform(.05,.98); x=90+u*540; y=420+body(u)*random.uniform(.55,.96); l.line([(x,y),(x+16,y-12)],2,fill=120)
l.done((.13,.13,.15),.9)
for a,b,t in [((228,440),(150,690),'gills blue inside'),((158,384),(250,200),'eyes white'),((520,440),(520,720),'no wounds')]: l.line([a,b],2,wob=.6); l.text(b[0]-50,b[1]+(40 if b[1]>400 else -10),t,'I',46)
for k,t in enumerate(['The gulls will not touch them.','','Something they breathe.','Not something they eat.']): l.text(70,850+k*64,t,'I',56)
l.done(INK['I']); s.ink(Image.fromarray((np.clip(nd.gaussian_filter((np.hypot(np.mgrid[0:H,0:W][1]-236,np.mgrid[0:H,0:W][0]-420)<46).astype(float),16),0,1)*150).astype('uint8')),BLUE,.7); sheets.append(s.age(tape=[(110,20,-.5),(W-110,24,.45)]))
# 11: Marta's letter home
s=Sheet(W,H,50,(.90,.87,.80)); l=s.layer(); l.text(500,92,'10 October','M',44)
for k,t in enumerate(['Dear Mum,','','We had the first real snow. I hang my','lantern out every night now, so that','the others find the door. Viktor says he','can see it from the top of the ridge.','','Jonas lost his glasses in the soup.','Elias says it improved the soup.','','Ines is worried about the lake. We all','sleep badly. There are men over on the','other side, and they do not wave back.','','But it is beautiful here, you should see','it. I will be home for Christmas. Tell']): l.text(70,170+k*58,t,'M',44)
l.done(INK['M'],.92); sheets.append(s.age(folds=[('y',.5)],stains=.7))
# 12: a radio card
s=Sheet(W,H,51,(.84,.86,.80)); l=s.layer(); head(l,'RADIO','CARD 2','KEEP BY THE SET'); 
for k,(a,b) in enumerate([('07 h','Morning report'),('13 h','Only if there is a storm'),('19 h','Evening report'),('','')]): l.text(64,200+k*60,a,'B',48); l.text(210,200+k*60,b,'P',48)
l.d.line([(56,350),(763,350)],fill=200,width=2)
for k,t in enumerate(['1.  Warm the set up for two minutes.','2.  Listen before you speak.','3.  Say who you are. Say it twice.','4.  No answer? Turn the aerial.','5.  Still none? Light the three fires.']): l.text(64,420+k*64,t,'P',44)
l.done(INK['P'],.85)
for k,(a,t) in enumerate([('J','9 Oct   19 h   nobody answers'),('J','10 Oct   7 h   nobody answers'),('J','10 Oct   19 h   hissing on every channel'),('M','11 Oct   somebody is doing this'),('E','11 Oct   19 h   tried for an hour')]): l.text(70,800+k*58,t,a,42 if a!='E' else 48); l.done(INK[a])
sheets.append(s.age(ring=(700,760,80),tape=[(W/2,20,0)]))
# 13: clouds, in pencil and a soft thumb
s=Sheet(W,H,52,(.90,.89,.85)); l=s.layer(); yy,xx=np.mgrid[0:H,0:W].astype(float)
def cloud(cx,cy,sx,sy,seed,flat):
    r=np.random.default_rng(seed); v=np.zeros((H,W)); lit=np.zeros((H,W))
    for i in range(46):
        a=r.uniform(-1,1); x=cx+a*sx; y=cy-(1-a*a)*sy*r.uniform(0,1); q=sy*r.uniform(.22,.5)*(1.1-abs(a)*.6); d=np.hypot(xx-x,(yy-y)*1.1)/q; b=np.clip(1-d*d,0,1)**.5; n=(xx-x)*-.5+(yy-y)*-.8; new=b>v; lit=np.where(new,np.clip(.5+n/q*.6,0,1),lit); v=np.maximum(v,b)
    m=nd.gaussian_filter(np.clip(v*2.2,0,1)*np.clip((cy+flat-yy)/14.,0,1),2.5); return m*(1-nd.gaussian_filter(lit,3))
sh=cloud(260,330,190,170,3,14)+cloud(560,620,210,110,8,10)*.9+cloud(250,880,170,90,15,8)*.7; hatch=.62+.38*np.sin((xx*.8+yy*1.0)*.55+1.5*noise(H,W,10,6)); s.ink(Image.fromarray((np.clip(sh*hatch*1.25,0,1)*255).astype('uint8')),(.16,.17,.20),.85)
l.text(60,90,'Clouds to know','J',62)
for x,y,t,u in [(480,300,'1','thunder by evening'),(70,640,'2','fair, no hurry'),(450,870,'3','snow in two days')]: l.text(x,y,t,'J',56); l.text(x+50 if x<400 else x,y+52,u,'J',42)
l.text(60,1060,'E. says 2 looks like Marta. M. is not speaking to E.','J',36); l.done(INK['J']); sheets.append(s.age())
# 14: how far the blue has come, week by week
s=Sheet(W,H,53,(.91,.895,.84)); l=s.layer()
for k in range(17): l.d.line([(90+k*40,180),(90+k*40,820)],fill=80,width=1); l.d.line([(90,180+k*40),(730,180+k*40)],fill=80,width=1)
l.done((.35,.52,.50),.7); l.text(60,96,'HOW FAR THE BLUE HAS COME','I',58); l.line([(90,820),(740,820)],5); l.line([(90,820),(90,170)],5); P=[]
for k,v in enumerate([25,40,60,85,130,200,300,430,590]):
    x=110+k*72; y=820-v*1.0; P.append((x,y)); l.line([(x-9,y-9),(x+9,y+9)],5); l.line([(x-9,y+9),(x+9,y-9)],5)
l.text(70,150,'metres from the river','I',38); 
for k,t in enumerate(['Aug','','','Sept','','','','Oct','']): l.text(96+k*72,864,t,'I',40)
l.done(INK['I']); l.line(P,5); l.line([P[-1],(730,140)],4,wob=1.5); l.done(BLUE)
for k,t in enumerate(['By November it is the whole lake.','','And the lake runs into the gorge,','and the gorge runs to the towns.']): l.text(70,940+k*56,t,'I',52)
l.done(INK['I']); sheets.append(s.age(tape=[(W/2,20,.06)]))
# 15: what Jonas saw at the other end of the river
s=Sheet(W,H,54,(.88,.86,.79)); l=s.layer(); l.text(60,90,'Up the river with Ines, 27 Sept.','J',50); l.line([(120,1000),(190,880),(170,760),(260,660),(250,540),(350,450),(420,330)],7,wob=3); l.line([(146,1006),(214,884),(196,766),(284,670),(276,548),(372,462),(442,340)],7,wob=3)
for x,y,q in [(560,330,140),(660,420,110),(90,520,90),(560,800,120),(700,740,90)]: l.line([(x-q,y+q*.6),(x-q*.3,y-q*.35),(x-q*.1,y-q*.12),(x+q*.12,y-q*.5),(x+q*.8,y+q*.55)],5,wob=2); [l.line([(x+q*.12+i*q*.07,y-q*.4+i*q*.1),(x+q*.02+i*q*.1,y-q*.02+i*q*.11)],2,fill=150) for i in range(6)]
l.d.rectangle([450,250,560,310],outline=255,width=5); l.d.rectangle([480,270,505,310],fill=255); l.line([(560,310),(620,250),(640,262),(580,322)],4); l.line([(610,256),(610,210)],4); l.text(440,232,'sheds','J',38); l.text(600,200,'lights, all night','J',38); l.text(300,420,'pipe','J',38,anchor='rs'); l.line([(450,300),(390,345)],8)
for x,y,t in [(330,560,'1.20 h  from here on no birds'),(300,700,'1.00 h  stones are blue'),(240,900,'0.20 h  smells of eggs')]: l.text(x,y,t,'J',38)
l.text(60,1076,'Counted nine men. Some of them carry guns. Went home quickly.','J',33); l.done(INK['J']); s.p=s.p; sheets.append(s.age(folds=[('x',.5),('y',.33),('y',.66)],stains=1.6))
o=np.zeros((H*3,W*5,3))
for k,q in enumerate(sheets): o[k//5*H:k//5*H+H,k%5*W:k%5*W+W]=q.p
Image.fromarray((np.clip(o,0,1)*255).astype('uint8')).save('assets/made/station_papers.jpg',quality=90)
# ---- the survey map on the wall, from the real land
src=open('../docs/map/maps/source/land.js').read(); HI=np.array(json.loads('['+re.search(r'HIGH=\[([^\]]+)\]',src)[1]+']'),float).reshape(131,151); TH=np.array([int(c) for c in re.search(r"THICK='(\d+)'",src)[1]],float).reshape(131,151)
mw,mh=2048,1545; X0,X1,Z0,Z1=-1100,1100,-1560,100
def px(x,z): return ((x-X0)/(X1-X0)*mw,(z-Z0)/(Z1-Z0)*mh)
gx=(np.linspace(X0,X1,mw)+1200)/16; gz=(np.linspace(Z0,Z1,mh)+1640)/16; G=np.meshgrid(gz,gx,indexing='ij'); hi=nd.map_coordinates(HI,G,order=3,mode='nearest'); th=nd.map_coordinates(TH,G,order=1,mode='nearest')
M=Sheet(mw,mh,60,(.90,.885,.82)); lake=nd.gaussian_filter((hi<-1.0).astype(float),2.5)>.5
lab,n=nd.label(lake); c=px(-20,-550); big=lab==lab[int(c[1]),int(c[0])]; lake=big
wood=nd.gaussian_filter(np.clip((th-2.2)/3.,0,1),4); M.p=M.p*(1-wood[...,None]*.55)+np.array([.70,.775,.62])*wood[...,None]*.55
gy,gg=np.gradient(nd.gaussian_filter(hi,3)); shade=np.clip((gg*.8+gy*.8)*.9,-1,1); M.p*=(1-.16*np.clip(shade,0,1)+.04*np.clip(-shade,0,1))[...,None]
for st,wd,a in ((20,1.05,.55),(100,2.1,.85)):
    z=hi/st; g=np.maximum(np.hypot(*np.gradient(z)),1e-4); m=np.clip(wd-np.abs(z-np.round(z))/g,0,1)*(~lake)*(g<.45); M.ink(Image.fromarray((m*255).astype('uint8')),(.52,.34,.20),a)
M.p[lake]=M.p[lake]*.25+np.array([.66,.80,.87])*.72; edge=nd.binary_dilation(lake,iterations=3)&~lake; M.p[edge]=(.16,.34,.50); L=M.layer()
U=lambda q:[px((a-600)*2,(b-820)*2) for a,b in q]
def smooth(p,n=14):
    a=np.array(p); t=np.arange(len(a)); tt=np.linspace(0,len(a)-1,len(a)*n); from scipy.interpolate import PchipInterpolator as Q; return [tuple(v) for v in np.stack([Q(t,a[:,0])(tt),Q(t,a[:,1])(tt)],1)]
west=smooth(U([[-500,690],[-20,590],[90,555],[190,520],[290,548],[430,548]])); east=smooth(U([[745,625],[830,672],[930,690],[1060,735],[1220,750],[1700,800]])); ins=lambda p:0<=p[0]<mw and 0<=p[1]<mh and not lake[int(p[1]),int(p[0])]
for r in (west,east): L.d.line([p for p in r if ins(p)],fill=255,width=11,joint='curve')
L.done((.24,.46,.62),.95)
for k in range(1,11): L.d.line([(mw*k/11,0),(mw*k/11,mh)],fill=60,width=1)
for k in range(1,8): L.d.line([(0,mh*k/8.3),(mw,mh*k/8.3)],fill=60,width=1)
L.d.rectangle([26,26,mw-26,mh-26],outline=255,width=4); L.d.rectangle([36,36,mw-36,mh-36],outline=200,width=1)
pk=nd.maximum_filter(nd.gaussian_filter(hi,6),size=260)==nd.gaussian_filter(hi,6)
for y,x in np.argwhere(pk&(hi>230)):
    if 90<x<mw-130 and 90<y<mh-90: L.d.polygon([(x,y-11),(x-10,y+8),(x+10,y+8)],fill=255); L.text(x+16,y+10,str(int(hi[y,x]*4+1210)),'P',28)
L.done((.22,.20,.16),.85)
# its title, on a clean field in the corner
L.d.rectangle([60,mh-190,560,mh-60],fill=255); M.ink(L.im,(.90,.885,.82),1.0,0); L=M.layer(); L.d.rectangle([60,mh-190,560,mh-60],outline=255,width=3); L.text(84,mh-132,'SURVEY SHEET 7','B',56); L.text(84,mh-84,'THE VALLEY AND THE LAKE   1 : 20 000','P',30); L.done((.20,.20,.18))
# the blue pencil: week by week out of the river
yy,xx=np.mgrid[0:mh,0:mw].astype(float); rx,ry=px(-345,-548); d=np.hypot(xx-rx,(yy-ry)*1.1)+30*noise(mh,mw,5,71,2); hat=.5+.5*np.sin((xx+yy*.7)*.42+1.3*noise(mh,mw,14,72)); a=np.clip(1.15-d/820.,0,1)**1.3*lake*(.35+.65*hat)*np.clip(.9+.3*noise(mh,mw,60,73),0,1); M.ink(Image.fromarray((np.clip(a,0,1)*235).astype('uint8')),(.02,.28,.66),.9); 
for k,dd in enumerate((150,330,560)):
    q=np.clip(3.2-np.abs(d-dd),0,1)*lake; M.ink(Image.fromarray((q*255).astype('uint8')),(.02,.16,.45),.95)
L=M.layer(); S9=[(-330,-552),(-256,-570),(-185,-530),(-110,-590),(-15,-545),(-60,-800),(-30,-262),(170,-610),(290,-570)]
for k,(x,z) in enumerate(S9): p=px(x,z); L.d.ellipse([p[0]-17,p[1]-17,p[0]+17,p[1]+17],outline=255,width=5); L.text(p[0]+20,p[1]-10,str(k+1),'I',54)
for t,(x,z) in (('August',(-300,-470)),('Sept.',(-150,-400)),('October',(70,-400))): p=px(x,z); L.text(p[0],p[1],t,'I',44)
m=px(-750,-760); L.d.ellipse([m[0]-95,m[1]-62,m[0]+95,m[1]+62],outline=255,width=7); L.d.ellipse([m[0]-88,m[1]-70,m[0]+100,m[1]+56],outline=255,width=4); L.text(m[0]-80,m[1]-86,'NOT ON ANY MAP','I',58); L.text(m[0]-44,m[1]+16,'mine','I',62); w=[p for p in west if ins(p)]
for k in range(3,len(w)-2,6):
    a,b=w[k],w[min(k+3,len(w)-1)]; n=math.atan2(b[1]-a[1],b[0]-a[0]); L.line([(a[0],a[1]-24),(b[0],b[1]-24)],4); L.line([(b[0]-14*math.cos(n-.5),b[1]-24-14*math.sin(n-.5)),(b[0],b[1]-24),(b[0]-14*math.cos(n+.5),b[1]-24-14*math.sin(n+.5))],4)
L.done((.03,.10,.34),.95)
h=px(-240,-1268); L.d.rectangle([h[0]-13,h[1]-10,h[0]+13,h[1]+14],fill=255); L.d.polygon([(h[0]-19,h[1]-8),(h[0],h[1]-26),(h[0]+19,h[1]-8)],fill=255); L.text(h[0]+28,h[1]+14,'us','J',54); b=px(-15,-1278); L.d.ellipse([b[0]-7,b[1]-7,b[0]+7,b[1]+7],fill=255); L.text(b[0]+14,b[1]+4,"Viktor's bench",'J',38); t_=px(300,-840); L.text(t_[0]+8,t_[1]+12,'tent. 2 men','J',44); L.line([(t_[0]-60,t_[1]),(t_[0]-34,t_[1]-34),(t_[0]-8,t_[1]),(t_[0]-60,t_[1])],4); L.done(INK['J'],.95)
M.age(folds=[('x',.25),('x',.5),('x',.75),('y',.5)],stains=.8)
# she tore a piece out of it, above the men's camp: where the cave is
cx,cy=px(640,-985); an=np.arctan2(yy-cy,xx-cx); rr=np.hypot((xx-cx)/1.25,yy-cy); r_=np.random.default_rng(4); edge=128+np.interp(an,np.linspace(-np.pi,np.pi,60),np.append(c:=nd.gaussian_filter1d(r_.normal(0,26,59),1.6,mode='wrap'),c[0]))+2.5*noise(mh,mw,90,80)
alpha=(rr>edge).astype(float); M.p=np.where(((rr>edge)&(rr<edge+10+3*noise(mh,mw,30,81)))[...,None],np.array([.95,.945,.92]),M.p)
Image.fromarray((np.clip(np.dstack([M.p,alpha]),0,1)*255).astype('uint8'),'RGBA').save('assets/made/station_map.png')
# ---- the rota, in chalk
w,h=1280,960; b=np.ones((h,w,3))*np.array([.055,.066,.062]); b+=(.014*noise(h,w,4,90)+.010*np.abs(noise(h,w,18,91)))[...,None]; yy,xx=np.mgrid[0:h,0:w]; b+=(np.clip(noise(h,w,3,92),0,2)*.016*(.6+.4*np.sin(xx*.02+yy*.06)))[...,None]
R=Sheet(w,h,90); R.p=b
def chalk(im,c=(.80,.80,.75)):
    a=np.asarray(im.filter(ImageFilter.GaussianBlur(1.0)),float)/255*np.clip(.60+.34*np.random.default_rng(3).standard_normal((h,w)),.08,1)*np.clip(.9+.18*noise(h,w,24,94),.3,1); R.p=R.p*(1-a[...,None])+np.array(c)*a[...,None]
L=Layer(R); L.text(60,110,'WHO DOES WHAT','J',100); L.text(820,106,'week of 6 Oct','J',62); xs=[60,300,480,660,840,1020,1200]
days=['Mo','Tu','We','Th','Fr','Sa','Su']; xs=[330+k*130 for k in range(7)]
for x,t in zip(xs,days): L.text(x,210,t,'J',62)
L.line([(60,236),(1230,230)],5,wob=1.5)
rows=[('cook',['Elias','Marta','Jonas','Elias','Viktor','Elias','Ines']),('wood',['Viktor','Jonas','Viktor','Ines','Elias','Jonas','Marta']),('06 h',['Jonas','Viktor','Jonas','Viktor','Jonas','Viktor','Jonas']),('lantern',['Marta']*7)]
for k,(t,n) in enumerate(rows):
    y=330+k*130; L.text(60,y,t,'J',66)
    for q,(x,v) in enumerate(zip(xs,n)):
        L.text(x-6,y-6,v,'J',42)
        if q<6 : L.line([(x+18,y+26),(x+32,y+42),(x+66,y+4)],6,wob=1) # done. On Sunday nobody ticked anything any more
chalk(L.im); L=Layer(R); L.text(70,880,"Ines's kit comes this week!",'I',84); L.line([(70,900),(740,892)],5,wob=2); L.text(880,880,'bring cake  E.','E',74); chalk(L.im,(.62,.76,.84)); Image.fromarray((np.clip(R.p,0,1)*255).astype('uint8')).save('assets/made/station_rota.jpg',quality=92)
# ---- labels: on strips of tape for the hooks, beds and mugs, and Marta's card
o=Image.new('RGBA',(1024,1024),(0,0,0,0))
for k,(n,hnd) in enumerate([('Ines','I'),('Marta','M'),('Elias','E'),('Jonas','J'),('Viktor','V')]):
    s=Sheet(480,150,100+k,(.83,.79,.66)); l=s.layer(); l.text(240,104,n,hnd,112,anchor='ms'); l.done(INK[hnd],.95); a=np.ones((150,480)); r=np.random.default_rng(k); e=8+np.cumsum(r.normal(0,1.6,150)); a[np.arange(480)[None,:]<e[:,None]]=0; a[np.arange(480)[None,:]>480-8-np.cumsum(r.normal(0,1.6,150))[:,None]]=0
    o.paste(Image.fromarray((np.clip(np.dstack([s.p,a]),0,1)*255).astype('uint8'),'RGBA'),(k%2*500,k//2*170))
s=Sheet(480,320,110,(.88,.85,.76)); l=s.layer(); l.text(40,100,'Leave it lit,','M',70); l.text(40,180,'so that they find','M',60); l.text(40,250,'the door.   M.','M',60); l.done(INK['M']); s.age(stains=1.0); o.paste(Image.fromarray((np.clip(np.dstack([s.p,np.ones((320,480))]),0,1)*255).astype('uint8'),'RGBA'),(500,340)); o.save('assets/made/station_labels.png')
# ---- the sign over the door: white letters on a board, worn by many winters
im=Image.new('L',(1656,180),0); ImageDraw.Draw(im).text((828,92),'MOUNTAIN WEATHER STATION',font=font('B',146),fill=255,anchor='mm'); a=np.asarray(im.filter(ImageFilter.GaussianBlur(1)),float)/255; a*=np.clip(1.25+.42*noise(180,1656,40,120)-.35*np.clip(noise(180,1656,9,121),0,3),0,1)
Image.fromarray((np.clip(np.dstack([np.ones((180,1656,3))*np.array([.80,.80,.75])*(1+.05*noise(180,1656,30,122))[...,None],a>.42]),0,1)*255).astype('uint8'),'RGBA').save('assets/made/station_sign.png')
