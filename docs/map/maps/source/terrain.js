//TERRAIN  (map units, 1 unit = 2 m; heights in metres; lake ice is 0)
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),lerp=(a,b,t)=>a+(b-a)*t,smooth=(a,b,v)=>{const t=clamp((v-a)/(b-a),0,1);return t*t*(3-2*t)};
const hash=(x,y)=>{let h=Math.imul(x,374761393)+Math.imul(y,668265263)|0;h=Math.imul(h^h>>>13,1274126177);return((h^h>>>16)>>>0)/4294967296};
const noise=(x,y)=>{const i=Math.floor(x),j=Math.floor(y),a=x-i,b=y-j,u=a*a*(3-2*a),v=b*b*(3-2*b);return lerp(lerp(hash(i,j),hash(i+1,j),u),lerp(hash(i,j+1),hash(i+1,j+1),u),v)*2-1};
const fbm=(x,y,o=4)=>{let s=0,a=.5;for(let i=0;i<o;i++){s+=a*noise(x,y);x=x*2.03+17;y=y*2.03-9;a*=.5}return s};
const PEAKS=[[600,1035,330,150],[1010,270,380,185],[500,60,350,165],[150,330,340,165],[170,800,380,170]];
const LAKE=[590,545,185,150];
const WEST=[[-500,690],[-20,590],[90,555],[190,520],[290,548],[430,548]],EAST=[[745,625],[830,672],[930,690],[1060,735],[1220,750],[1700,800]];
const segD=(x,y,L)=>{let b=1e9;for(let i=1;i<L.length;i++){const[ax,ay]=L[i-1],[bx,by]=L[i],t=clamp(((x-ax)*(bx-ax)+(y-ay)*(by-ay))/((bx-ax)**2+(by-ay)**2),0,1);b=Math.min(b,Math.hypot(x-ax-(bx-ax)*t,y-ay-(by-ay)*t))}return b};
const lakeD=(x,y)=>{const dx=x-LAKE[0],dy=y-LAKE[1],r=Math.hypot(dx,dy)||1,k=Math.hypot(dx/LAKE[2],dy/LAKE[3])||1e-6;return r-r/k+fbm(x*.02+9,y*.02,3)*16};
const FLAT=[[535,757,28,50,12],[600,820,8,36,41],[770,395,10,34,null],[480,185,7,50,172],[905,335,6,30,172],[225,440,8,26,null]];
// distance in from the rim that closes the valley: 0 at the edge of the map
const rim=(x,y)=>(1-(Math.abs((x-600)/600)**4+Math.abs((y-520)/520)**4)**.25)*560+fbm(x*.014+70,y*.014,3)*26;
const base=(x,y)=>{
  let m=0;for(const[a,b,h,s]of PEAKS)m+=h*Math.exp(-((x-a)**2+(y-b)**2)/(s*s));
  const rg=1-Math.abs(fbm(x*.011+40,y*.011,3))*3.2;let h=9+m*(.8+rg*.24)+fbm(x*.024,y*.024)*9;
  h+=70*Math.exp(-((x-930)**2+(y-600)**2)/(150*150));
  const e=rim(x,y);h+=70*smooth(105,36,e)+110*smooth(38,24,e);
  const gw=segD(x,y,WEST),ge=segD(x,y,EAST);
  h+=45*Math.exp(-(gw*gw)/(70*70))*smooth(470,330,x)+40*Math.exp(-(ge*ge)/(60*60))*smooth(740,800,x);
  const a=Math.atan2(y-LAKE[1],x-LAKE[0])*180/Math.PI,steep=smooth(-34,-22,a)*smooth(88,76,a),d=lakeD(x,y);
  h=lerp(h,Math.max(h,34),steep*smooth(90,20,d));
  h=lerp(-8,h,smooth(0,lerp(46,6,steep),d));
  const cut=g=>smooth(5,15,g);
  h=lerp(Math.min(h,-1),h,cut(gw));h=lerp(Math.min(h,-1),h,cut(ge));
  return h};
for(const f of FLAT)if(f[4]===null)f[4]=base(f[0],f[1]);
const height=(x,y)=>{let h=base(x,y);for(const[a,b,r,R,v]of FLAT){const t=smooth(r,R,Math.hypot(x-a,y-b));if(t<1&&h>0)h=lerp(v,h,t)}return h};
// 1 = thinnest: the deep middle, and where the river's current runs in
const thin=(x,y)=>clamp(Math.max(1.25-Math.hypot((x-600)/1.15,y-555)/72,1.3-Math.hypot(x-425,y-548)/62)+fbm(x*.03,y*.03)*.5,0,1);
const FLAGS=[[728,430],[714,520],[672,618],[574,692]];
const ROUTES={
1:[{pts:[[600,820],[622,872]],back:1}],
2:[{pts:[[600,820],[540,764],[506,694],[492,618],[528,500],[630,432],[715,428],[770,395]]},{pts:[[770,395],[715,436],[640,500],[592,575],[560,660],[546,755],[600,820]]}],
3:[{pts:[[600,820],[548,760],[574,692],[672,618],[714,520],[722,436],[680,372],[610,318],[545,262],[480,185]],back:1}],
4:[{pts:[[600,820],[552,762],[574,692],[672,618],[714,520],[728,430],[738,372],[800,318],[862,312],[905,335]]},{pts:[[905,335],[850,356],[795,352],[735,378],[700,428],[700,520],[660,618],[566,690],[542,758],[600,820]]}],
5:[{pts:[[600,820],[535,757]]}]};
//END
