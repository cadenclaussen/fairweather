// The minimap options on the map page: 12 designs, each as a minimap (M) and an expanded map (B).
{
const $=i=>document.getElementById(i);
const pic=(n,st='')=>`<img class="bg" loading="lazy" alt="" src="menus/${n}.jpg" style="${st}">`;
const sh=g=>`<div class="sh" style="background:${g}"></div>`;
const blur=n=>pic(n,'filter:blur(.9cqw) brightness(.5);transform:scale(1.05)');
const SRC=s=>`maps/${s}.${s.startsWith('lines')?'png':'jpg'}`;
// Where the player stands and looks in each picture, in map units and degrees from north. From godot/scripts/shots.gd.
const V={lake:[584.5,727,21],west:[604,826,-43],tail:[597,835,7],meadow:[564,781,-47],peak:[535,757,164]};
const HOME=[600,820],GOAL=[480,185],PLACES=[['The meadow',535,757,-1],['The camp',770,395,1],['Weather station',480,185,-1]];
const FL=[[728,430],[714,520],[672,618],[574,692]];
const WALK=[[[600,820],[540,764],[506,694],[492,618],[528,500],[630,432],[715,428],[770,395]],[[600,820],[548,760],[574,692],[672,618],[714,520],[722,436],[680,372],[610,318],[545,262],[480,185]],[[600,820],[606,848],[622,872]]];
const NAMES=[[600,975,'First mountain'],[1010,235,'Second mountain'],[520,55,'Third mountain'],[150,335,'Fourth mountain'],[165,865,'Fifth mountain']];
const spl=P=>{let s=`M${P[0]}`;for(let i=0;i<P.length-1;i++){const a=P[i-1]||P[i],b=P[i],c=P[i+1],d=P[i+2]||c;s+=`C${b[0]+(c[0]-a[0])/6},${b[1]+(c[1]-a[1])/6} ${c[0]-(d[0]-b[0])/6},${c[1]-(d[1]-b[1])/6} ${c}`}return s};
const flags=FL.flatMap((p,i)=>i<3?[0,1,2].map(k=>[p[0]+(FL[i+1][0]-p[0])*k/3,p[1]+(FL[i+1][1]-p[1])*k/3]):[p]);
// c: colours and lettering. ink, halo, walk, home, u (size of a mark in map units), font, fs, steps (footprints)
const C=o=>({ink:'#fff',halo:'rgba(6,9,16,.75)',walk:'rgba(255,255,255,.75)',home:'#ffb648',flag:'#ffd21f',font:'Cinzel,Palatino,serif',up:1,fs:31,u:12,...o});
const PAPER=C({ink:'#3a2d1c',halo:'rgba(236,226,196,.9)',walk:'#6d5433',home:'#c4661a',flag:'#c99a12',font:'Caveat,"Bradley Hand",cursive',up:0,fs:50});
const walk=c=>`<g class="k-walk" fill="none" stroke="${c.walk}" stroke-linecap="round">${WALK.map(w=>c.steps?`<path d="${spl(w)}" stroke-width="${c.u*.42}" stroke-dasharray="${c.u*.5} ${c.u*1.5}" transform="translate(${-c.u*.28} 0)"/><path d="${spl(w)}" stroke-width="${c.u*.42}" stroke-dasharray="${c.u*.5} ${c.u*1.5}" stroke-dashoffset="${c.u}" transform="translate(${c.u*.28} 0)"/>`:`<path d="${spl(w)}" stroke-width="${c.u*.34}" stroke-dasharray="${c.u*.1} ${c.u*.85}"/>`).join('')}</g>`;
const flg=c=>`<g class="k-flag">${flags.map(([x,y])=>`<path d="M${x} ${y}v${-c.u*1.7}l${c.u} ${c.u*.42} ${-c.u} ${c.u*.42}" fill="${c.flag}" stroke="${c.ink}" stroke-width="${c.u*.14}"/>`).join('')}</g>`;
const flame=(x,y,u,f,h)=>`<path transform="translate(${x} ${y}) scale(${u/10})" d="M0-15C2-8 9-5 9 3A9 9 0 0 1-9 3C-9-1-6-3-5-7-3-5-2-4-2-2 1-5 1-10 0-15Z" fill="${f}" stroke="${h}" stroke-width="2.4" paint-order="stroke"/>`;
const you=(x,y,a,u,f,h)=>`<path transform="translate(${x} ${y}) rotate(${a}) scale(${u/10})" d="M0-15L10 12 0 6-10 12Z" fill="${f}" stroke="${h}" stroke-width="3" paint-order="stroke" stroke-linejoin="round"/>`;
const word=(x,y,t,c,end,k=1)=>`<text x="${x}" y="${y}" text-anchor="${end<0?'end':end?'start':'middle'}" style='font:${c.up?500:700} ${c.fs*k}px ${c.font};${c.up?'text-transform:uppercase;letter-spacing:.03em;':''}fill:${c.ink};stroke:${c.halo};stroke-width:${c.fs*k*.2}px;stroke-linejoin:round'>${t}</text>`;
// the marks of an expanded map, in map units
const marks=(v,c)=>{const[x,y,a]=V[v];return walk(c)+flg(c)+
  `<g class="k-name" opacity=".75">${NAMES.map(([x,y,t])=>word(x,y,t,c,0,.85)).join('')}</g>`+
  `<g class="k-place">${PLACES.map(([t,x,y,s])=>`<circle cx="${x}" cy="${y}" r="${c.u*.62}" fill="${c.ink}" stroke="${c.halo}" stroke-width="${c.u*.4}" paint-order="stroke"/>`+word(x+s*c.u*1.6,y+c.fs*.32,t,c,s)).join('')}</g>`+
  `<g class="k-goal"><circle cx="${GOAL[0]}" cy="${GOAL[1]}" r="${c.u*1.7}" fill="none" stroke="${c.home}" stroke-width="${c.u*.4}"/></g>`+
  `<g class="k-home">${flame(...HOME,c.u*1.25,c.home,c.halo)}${word(HOME[0]+c.u*2,HOME[1]+c.fs*.35,'The wreck',c,1)}</g>`+you(x,y,a,c.u*1.25,c.you||c.ink,c.halo)};
const north=(x,y,c,k=1)=>`<g class="k-north" transform="translate(${x} ${y}) scale(${k})"><path d="M0-34L9 0 0-6-9 0Z" fill="${c.ink}"/>${word(0,c.fs*1.05,'N',c,0)}</g>`;
const WIDE='-325 0 1850 1040',SHEET='0 0 1200 1040';
const wide=(s,v,c,st='')=>`<svg class="full" viewBox="${WIDE}" preserveAspectRatio="xMidYMid slice" style="${st}"><image href="${SRC(s)}" x="-325" width="1850" height="1040"/>${marks(v,c)}${north(1330,110,c,1.3)}</svg>`;
const sheet=(s,v,c)=>`<svg viewBox="${SHEET}" style="width:100%;height:100%"><image href="${SRC(s)}" width="1200" height="1040"/>${marks(v,c)}${north(1120,90,c,1.2)}</svg>`;
// a minimap centred on the player. turn: it turns with the view. round: marks further away wait on a round rim
const mini=(s,v,c,{R=64,turn=1,round=1,rim='',im=''}={})=>{const[px,py,a]=V[v],r=turn?-a:0,q=r*Math.PI/180;
  const to=(x,y)=>{const dx=x-px,dy=y-py,X=dx*Math.cos(q)-dy*Math.sin(q),Y=dx*Math.sin(q)+dy*Math.cos(q),m=R*.84,d=round?Math.hypot(X,Y):Math.max(Math.abs(X),Math.abs(Y)),k=d>m?m/d:1;return[X*k,Y*k,k<1]};
  const u=R*.09,dot=(cl,x,y,f)=>{const[X,Y,off]=to(x,y);return`<g class="${cl}">${f(X,Y,off)}</g>`},nx=to(px,py-9999);
  return`<svg viewBox="${-R} ${-R} ${2*R} ${2*R}"><g transform="rotate(${r}) translate(${-px} ${-py})"><image href="${SRC(s)}" x="440" y="655" width="240" height="240" style="${im}"/>${walk({...c,u:u*.9})}${flg({...c,u:u*.9})}</g>${rim}`+
  PLACES.map(([,x,y])=>dot('k-place',x,y,(X,Y,o)=>`<circle cx="${X}" cy="${Y}" r="${o?u*.42:u*.55}" fill="${c.ink}" stroke="${c.halo}" stroke-width="${u*.35}" paint-order="stroke"/>`)).join('')+
  dot('k-goal',...GOAL,(X,Y)=>`<circle cx="${X}" cy="${Y}" r="${u}" fill="none" stroke="${c.home}" stroke-width="${u*.35}"/>`)+
  dot('k-home',...HOME,(X,Y)=>flame(X,Y,u*.95,c.home,c.halo))+
  `<g class="k-north">${word(nx[0]*.8,nx[1]*.8+R*.07,'N',{...c,fs:R*.2},0)}</g>`+you(0,0,turn?0:a,u*1.05,c.you||c.ink,c.halo)+'</svg>'};
const mm=(h,st='',cl='')=>`<div class="mm ${cl}" style="${st}">${h}</div>`;
const RND='border-radius:50%;overflow:hidden;';
const keys='<div class="key" style="left:3%;bottom:4%"><b>M</b> close</div>';
const paper=(h,st,f='folds')=>`<div style="background:#e9deba;box-shadow:0 1.4cqw 4cqw rgba(0,0,0,.55);${st}">${h}<div class="${f}" style="position:absolute;inset:0"></div></div>`;
const HOLD='left:50%;top:4%;height:92%;aspect-ratio:1200/1040;';
const L=C({ink:'#fff',halo:'rgba(10,16,26,.6)'}),INK=C({ink:'#0d2036',halo:'rgba(235,244,250,.7)',walk:'rgba(13,32,54,.8)',home:'#b8560f'});
const AMB=C({ink:'#ffb23c',halo:'#0c0a06',walk:'#ffb23c',home:'#ffe2a6',flag:'#ffb23c',you:'#ffe2a6',font:'"Courier New",ui-monospace,monospace',fs:31});
const SCR=C({ink:'#2b1c03',halo:'rgba(226,170,50,.55)',walk:'#3d2806',home:'#f6ecd2',flag:'#f6ecd2',you:'#f6ecd2',font:'"Stardos Stencil",Rockwell,serif',fs:33});
const NIGHT=C({ink:'#dbe8f5',halo:'rgba(8,14,24,.8)',walk:'rgba(190,215,240,.55)'});
const SNOW=C({ink:'#24344a',halo:'#f8fafc',walk:'#5877a0',home:'#c4661a',steps:1});
const BIRO=C({ink:'#26397a',halo:'rgba(240,237,226,.9)',walk:'#26397a',home:'#26397a',flag:'#c99a12',font:'Caveat,"Bradley Hand",cursive',up:0,fs:50});
const PLATE='linear-gradient(160deg,#d59a1c,#b87c12 55%,#8a5a0c)';
const scratch='filter:brightness(0) opacity(.72) drop-shadow(1px 1px 0 rgba(255,226,150,.65))';
const rivets=(n,t)=>[...Array(n)].map((_,i)=>`<i style="left:${2+i*(95/(n-1))}%;top:${t}%;width:1cqw;height:1cqw;border-radius:50%;background:#a06c10;box-shadow:inset .15cqw .15cqw .2cqw rgba(50,30,0,.6)"></i>`).join('');
// the strip and the rings have no land in them, only directions from the player
const bear=(v,x,y)=>{const[a,b,h]=V[v],d=((Math.atan2(x-a,b-y)*180/Math.PI-h)%360+540)%360-180;return[d,Math.hypot(x-a,y-b)*2/3.7/60]};
const strip=v=>{const h=V[v][2],X=d=>500+d*6.6,vis=d=>Math.abs(d)<72;let o='';
  for(let a=0;a<360;a+=15){const d=((a-h)%360+540)%360-180;if(vis(d))o+=a%45?`<path d="M${X(d)} 34v14" stroke="#fff" stroke-width="2" opacity=".65"/>`:`<g class="${a?'':'k-north'}">${word(X(d),48,['N','NE','E','SE','S','SW','W','NW'][a/45],{...L,fs:a%90?24:32},0)}</g>`}
  for(const[t,x,y]of PLACES){const[d]=bear(v,x,y);if(vis(d))o+=`<g class="k-place"><circle cx="${X(d)}" cy="80" r="7" fill="#fff"/>${word(X(d),112,t,{...L,fs:23},0)}</g>`}
  const[d]=bear(v,...HOME),e=Math.max(-70,Math.min(70,d));o+=`<g class="k-home">${flame(X(e),80,12,'#ffb648','rgba(6,9,16,.7)')}${vis(d)?'':`<path d="M${X(e)+(d>0?20:-20)} 72l${d>0?10:-10} 8 ${d>0?-10:10} 8" fill="none" stroke="#ffb648" stroke-width="3.5"/>`}</g>`;
  const[g]=bear(v,...GOAL);if(vis(g))o+=`<g class="k-goal"><circle cx="${X(g)}" cy="80" r="14" fill="none" stroke="#ffb648" stroke-width="3.5"/></g>`;
  return`<svg viewBox="0 0 1000 125" style="left:22%;top:3%;width:56%"><path d="M30 60H970" stroke="#fff" stroke-width="1.5" opacity=".5"/><path d="M500 6l8 12h-16z" fill="#fff"/>${o}</svg>`};
const rings=v=>{const S=78,at=(x,y)=>{const[d,m]=bear(v,x,y),r=d*Math.PI/180;return[Math.sin(r)*m*S,-Math.cos(r)*m*S,m]};let o='';
  for(const m of[2,4,6])o+=`<circle r="${m*S}" fill="none" stroke="#fff" stroke-width="1.6" opacity="${.62-m*.06}"/>${word(m*S*.72+8,m*S*.72,`${m} min`,{...L,fs:26},1)}`;
  for(const[t,x,y,s]of PLACES){const[X,Y,m]=at(x,y);o+=`<g class="k-place"><circle cx="${X}" cy="${Y}" r="8" fill="#fff"/>${word(X+s*18,Y+9,t,L,s)}</g>`}
  const[X,Y]=at(...HOME);o+=`<g class="k-home">${flame(X,Y,13,'#ffb648','rgba(6,9,16,.7)')}${word(X+22,Y+12,'The wreck',L,1)}</g>`;
  const g=at(...GOAL);o+=`<g class="k-goal"><circle cx="${g[0]}" cy="${g[1]}" r="20" fill="none" stroke="#ffb648" stroke-width="4"/></g>`;
  const q=-V[v][2]*Math.PI/180;o+=`<g class="k-north">${word(Math.sin(q)*500,-Math.cos(q)*500+10,'N',{...L,fs:34},0)}</g>`;
  return`<svg class="full" viewBox="-960 -540 1920 1080">${o}${you(0,0,0,15,'#fff','rgba(6,9,16,.6)')}</svg>`};
const compass=v=>`<svg viewBox="-100 -100 200 200"><defs><radialGradient id="cg"><stop offset=".6" stop-color="#efe6cd"/><stop offset="1" stop-color="#cbbd96"/></radialGradient></defs><circle r="97" fill="#8a6a30"/><circle r="97" fill="none" stroke="#c9a35a" stroke-width="5"/><circle r="82" fill="url(#cg)" stroke="#4a3817" stroke-width="3"/><g transform="rotate(${-V[v][2]})">${[...Array(36)].map((_,i)=>`<path d="M0-77v${i%9?6:13}" stroke="#3a2d1c" stroke-width="${i%9?1.4:3}" transform="rotate(${i*10})"/>`).join('')}${['N','E','S','W'].map((t,i)=>{const a=i*Math.PI/2;return`<g class="${i?'':'k-north'}">${word(Math.sin(a)*52,-Math.cos(a)*52+8,t,{...PAPER,font:'Cinzel,Palatino,serif',fs:24,halo:'none'},0)}</g>`}).join('')}<path d="M0-66L9 0H-9Z" fill="#c4661a"/><path d="M0 66L9 0H-9Z" fill="#3a2d1c"/></g><circle r="6" fill="#c9a35a" stroke="#3a2d1c" stroke-width="2"/><path d="M-60-52A80 80 0 0 1 10-79" stroke="#fff" stroke-width="7" opacity=".45" fill="none" stroke-linecap="round"/></svg>`;
const FADE='-webkit-mask:radial-gradient(#000 52%,transparent 71%);mask:radial-gradient(#000 52%,transparent 71%);';

// name, what it is, the catch, minimap, expanded map
const D=[
['Folded paper','Wren’s paper map. The minimap is the bit he has folded to the top; opening it unfolds the whole sheet, with places written in by hand.','Easy to build. Looks the most like something he would really have.',
 pic('day_meadow')+mm(paper(mini('paper_small','meadow',PAPER,{turn:0,round:0}),'position:absolute;inset:0;transform:rotate(1.6deg);clip-path:polygon(0 0,82% 0,100% 15%,100% 100%,0 100%)','folds few')),
 blur('day_meadow')+paper(sheet('paper_big','meadow',PAPER),HOLD+'transform:translateX(-50%) rotate(-.6deg)')+keys],
['Round window','A small round view of the valley from above, in the game’s own colours. Opening it fills the screen with the whole valley.','Easy to build, and the easiest to read. Also the most like other games.',
 pic('gold_lake')+mm(mini('real_small','lake',L),RND+'box-shadow:0 0 0 .3cqw rgba(255,255,255,.85),0 .4cqw 2cqw rgba(0,0,0,.5)'),
 wide('real_big','lake',C({halo:'rgba(10,24,26,.85)'}))+keys],
['Only lines','White height lines straight on the picture, with no box around them. Opening it blurs what is on the screen, like your Esc screen, and the lines spread across it.','Easy to build. Matches the blur and the Carved lettering you picked. A little harder to read over bright snow.',
 pic('sunset_lake')+mm(sh('radial-gradient(rgba(8,12,20,.62) 45%,transparent 71%)')+mini('lines_small','lake',L),FADE),
 blur('sunset_lake')+wide('lines_big','lake',L)+keys],
['Directions only','No land at all. A thin strip at the top shows which way things are, and opening it shows how far away they are in minutes of walking.','Easy to build. The prototype had a strip like this. It does not show cliffs or rivers in the way.',
 pic('day_lake')+sh('linear-gradient(180deg,rgba(6,9,16,.5),transparent 24%)')+strip('lake'),
 blur('day_lake')+rings('lake')+keys],
['Compass and map in hand','A real compass in the corner instead of a minimap. Opening the map means holding the paper up in front of you, while the world goes on behind it.','Some work: the paper should move like a real object. The least help, and the tensest.',
 pic('gold_west')+mm(compass('west'),'filter:drop-shadow(0 .6cqw 1cqw rgba(0,0,0,.6))'),
 pic('gold_west')+`<div style="left:0;right:0;bottom:-9%;height:88%;perspective:90cqw;perspective-origin:50% 0">${paper(sheet('paper_big','west',PAPER),'position:absolute;left:50%;bottom:0;height:100%;aspect-ratio:1200/1040;transform:translateX(-50%) rotateX(38deg);transform-origin:50% 100%')}</div><div class="key" style="right:3%;top:5%">The game goes on</div>`],
['Drawn as you walk','The paper starts empty. Land appears in ink only where Wren has been, so the map is the story of your own trip.','Some work: the game has to remember where you walked, and save it. The best reason to explore.',
 pic('day_tail_view')+mm(paper(mini('known_small','tail',PAPER,{turn:0,round:0,R:58}),'position:absolute;inset:0;border-radius:.4cqw;transform:rotate(-1.2deg)','x')),
 blur('day_tail_view')+paper(sheet('known_big','tail',PAPER),HOLD+'transform:translateX(-50%) rotate(.5deg)','x')+keys],
['Wiped from the frost','The map sits in a round patch cleared from frosted glass. Opening it frosts the whole screen, with the valley scratched into the ice.','Easy to build, the frost already exists. It must not look like Wren is freezing.',
 pic('dusk_west')+mm(`<div style="${RND}"><img alt="" src="menus/cold_1_warmth_00.jpg" style="width:200%;height:200%;max-width:none;object-fit:cover;object-position:0 0"></div>`+`<div style="inset:9%;width:82%;height:82%;${RND}background:rgba(16,26,40,.8);box-shadow:0 0 1cqw .5cqw rgba(16,26,40,.6)">${mini('lines_small','west',L).replace('<svg','<svg style="width:100%;height:100%"')}</div>`),
 pic('cold_1_warmth_00','transform:scale(1.12);transform-origin:100% 0;filter:brightness(1.25)')+sh('radial-gradient(ellipse at center,rgba(214,230,242,.62) 30%,rgba(214,230,242,.2) 75%)')+wide('lines_big','west',INK).replace('<image','<image style="filter:brightness(0) sepia(1) hue-rotate(180deg) opacity(.8)"')+'<div class="key" style="left:3%;bottom:4%;color:#0d2036;text-shadow:none"><b>M</b> close</div>'],
['The helicopter’s screen','The navigation screen from the wreck, glowing amber. The minimap is a small round gauge, and opening it shows the cracked screen.','Easy to build. Wren would have to take it from the cockpit first, which could be a small task on Day 1.',
 pic('sunset_west')+mm(`<div style="${RND}background:#1b1e20;border:.9cqw solid #2f3437;box-shadow:0 0 0 .2cqw #5b6064,0 .6cqw 2cqw rgba(0,0,0,.6)">${mini('amber_small','west',AMB).replace('<svg','<svg style="width:100%;height:100%"')}</div>`),
 blur('sunset_west')+`<div style="left:50%;top:5%;height:90%;width:66cqw;transform:translateX(-50%);background:linear-gradient(#383d40,#1f2325);border-radius:2cqw;box-shadow:0 1.4cqw 5cqw rgba(0,0,0,.6);padding:2.2cqw 6cqw"><div style="position:relative;height:100%;border-radius:.8cqw;overflow:hidden;background:#0c0a06;display:grid;justify-content:center"><svg viewBox="${SHEET}" style="height:46.2cqw;aspect-ratio:1200/1040"><image href="maps/amber_big.jpg" width="1200" height="1040"/>${marks('west',AMB)}${north(1120,90,AMB,1.2)}<path d="M1200 700L1010 770 930 742 850 800M1010 770L980 900 900 1040M930 742L900 640" stroke="#ffe2a6" stroke-width="2.4" fill="none" opacity=".6"/></svg></div></div>`+keys],
['Scratched into the wreck','The valley scratched into a piece of the helicopter’s yellow metal. Wren carries a small plate, and the full map is on the side of the wreck.','Easy to build. Dark on yellow is easy to read in any weather, but it is a strong colour to have on screen all the time.',
 pic('gold_peak')+mm(`<div style="background:${PLATE};border-radius:.8cqw;box-shadow:0 .6cqw 2cqw rgba(0,0,0,.55);overflow:hidden">${mini('lines_small','peak',SCR,{turn:0,round:0,im:scratch,R:60}).replace('<svg','<svg style="width:100%;height:100%"')}</div>`),
 sh(PLATE)+rivets(14,3)+rivets(14,95)+wide('lines_big','peak',SCR).replace('<image',`<image style="${scratch}"`)+'<div class="key" style="left:3%;bottom:8%;color:#2b1c03;text-shadow:none"><b>M</b> close</div>'],
['Lights in the dark','The valley at night. The land is nearly black, the thin ice glows blue, and your fire is the warmest thing on it. A strange light blinks where nobody has been yet.','Easy to build. The mood is close to the first night, but it looks the same by day.',
 pic('lake','filter:brightness(1.3)')+mm(mini('night_small','lake',NIGHT)+'',FADE),
 wide('night_big','lake',NIGHT)+'<div class="k-home" style="position:absolute;left:50%;top:78.8%;width:14cqw;height:14cqw;margin:-7cqw;border-radius:50%;background:radial-gradient(rgba(255,170,70,.5),transparent 65%);pointer-events:none"></div><div class="star" style="left:66.2%;top:31.6%"></div>'+keys],
['Tracks in the snow','A white model of the valley, with your own footprints across it. The forest is still gold in places.','Easy to build. Lovely with Day 4, when everything turns white, but bright at night.',
 pic('day_lake')+mm(mini('snow_small','lake',SNOW),RND+'box-shadow:0 .4cqw 2cqw rgba(20,30,50,.55)'),
 wide('snow_big','lake',SNOW)+'<div class="key" style="left:3%;bottom:4%;color:#24344a;text-shadow:none"><b>M</b> close</div>'],
['Two halves','On Day 1 Tomas draws you a rough map in pen, with only your side of the lake. On Day 2 you find the lookouts’ printed map and tape it on, with the meadow circled.','Some work, but it follows the story: the map gets better exactly when Wren finds theirs.',
 pic('dusk_lake')+mm(paper(mini('sketch_small','lake',BIRO,{turn:0,round:0}),'position:absolute;inset:0;transform:rotate(-1.5deg)','folds few')),
 blur('dusk_lake')+`<div style="${HOLD}transform:translateX(-50%)">${[['sketch',BIRO,'polygon(1% 63%,99% 61%,100% 100%,0 100%)','rotate(.7deg)',''],['print',C({ink:'#1d2b36',halo:'rgba(236,240,226,.9)',walk:'#26397a',home:'#26397a',font:'"National Park","Trebuchet MS",sans-serif',up:0,fs:36}),'polygon(0 0,100% 0,100% 76.2%,72% 75.4%,40% 76.6%,0 75.6%)','rotate(-.5deg)','<ellipse cx="535" cy="757" rx="46" ry="30" fill="none" stroke="#26397a" stroke-width="5"/>']].map(([s,c,p,t,x])=>`<div style="position:absolute;inset:0;transform:${t};filter:drop-shadow(0 .6cqw 1cqw rgba(0,0,0,.5))"><svg viewBox="${SHEET}" style="width:100%;height:100%;clip-path:${p}"><image href="maps/${s}_big.jpg" width="1200" height="1040"/>${marks('lake',c)}${x}${s=='print'?north(1120,90,c,1.2):''}</svg></div>`).join('')}${[14,80].map(x=>`<i style="position:absolute;left:${x}%;top:72%;width:5cqw;height:3.6cqw;background:rgba(238,230,190,.62);transform:rotate(${x/5-9}deg)"></i>`).join('')}</div>`+keys]];

const SETS=[
['Goes with your menus','The same blur and the same lettering as the screens you picked. This is the one I would choose.',['M3','B3']],
['A map you earn','It starts almost empty and fills in with your own walks.',['M6','B6']],
['Least help','A compass in the corner, and a paper map that does not stop the game.',['M5','B5']],
['Part of the story','Tomas’s drawing first, then the lookouts’ map.',['M12','B12']]];
const WANT=[['The wreck and your fire','home'],['Places you have found','place'],['Where you have walked','walk'],['The flags, once found','flag'],['North','north'],['Your next goal','goal'],['Names of the mountains','name'],['A warning on thin ice'],['Marks you put down yourself'],['Animal tracks you have seen']];
const HOW=[['Corner',['Bottom right','Top right','Top left']],['The minimap',['Always there','Only when you stand still','Only while you hold a key']],['Turning',['Turns the way you look','North always up']],['When the big map is open',['The game stops','The game goes on']],['When you get it',['From the start','From Tomas on Day 1','You find it in the wreck']]];
const ALL=D.flatMap((d,i)=>[{id:`M${i+1}`,n:d[0],h:d[3],k:'minimap'},{id:`B${i+1}`,n:d[0],h:d[4],k:'expanded map'}]),KEY='fairweather-maps';
let st={p:[],w:[0,1,2,3,4],h:[0,0,0,0,0]};
try{st={...st,...JSON.parse(localStorage.getItem(KEY)||'{}')}}catch{}
const half=(a,t)=>`<div id="${a.id}"><div class="fr" data-mg="${a.id}">${a.h}</div><div class="cap"><div><b>${a.id}. ${t}</b></div><button data-mp="${a.id}" aria-label="Pick ${a.id}, ${a.n}, ${a.k}">Pick</button></div></div>`;
$('pCards').innerHTML=D.map((d,i)=>`<div class="duo"><div class="hd"><div><h4>${i+1}. ${d[0]}</h4><p>${d[1]}</p><p class="c">${d[2]}</p></div><button data-both="${i+1}">Pick both</button></div><div class="two">${half(ALL[i*2],'Minimap')}${half(ALL[i*2+1],'Expanded map')}</div></div>`).join('');
$('pSets').innerHTML=SETS.map(([n,d,p],i)=>`<div><b>${n}</b><p>${d} ${p.join(' and ')}.</p><button data-mset="${i}">Pick this pair</button></div>`).join('');
$('pWant').innerHTML=WANT.map((w,i)=>`<button data-mw="${i}">${w[0]}</button>`).join('');
$('pHow').innerHTML=HOW.map(([n,o],i)=>`<div class="how" role="group" aria-label="${n}"><b>${n}</b><div class="row">${o.map((x,j)=>`<button data-mh="${i},${j}">${x}</button>`).join('')}</div></div>`).join('');
const text=()=>{const by=k=>ALL.filter(a=>a.id[0]==k&&st.p.includes(a.id)).map(a=>`${a.id} ${a.n}`).join(', ')||'none yet';
  return`Fairweather map picks\nMinimap: ${by('M')}\nExpanded map: ${by('B')}\nIt shows: ${WANT.filter((w,i)=>st.w.includes(i)).map(w=>w[0]).join(', ')||'nothing yet'}\n${HOW.map(([n,o],i)=>`${n}: ${o[st.h[i]]}`).join('\n')}`};
const show=()=>{
  for(const el of[$('maps'),$('pBig')]){el.dataset.corner=HOW[0][1][st.h[0]];WANT.forEach((w,i)=>w[1]&&el.classList.toggle('s-'+w[1],st.w.includes(i)))}
  document.querySelectorAll('[data-mp]').forEach(b=>{const on=st.p.includes(b.dataset.mp);b.setAttribute('aria-pressed',on);b.textContent=on?'Picked':'Pick'});
  document.querySelectorAll('[data-both]').forEach(b=>{const on=['M','B'].every(k=>st.p.includes(k+b.dataset.both));b.setAttribute('aria-pressed',on);b.textContent=on?'Both picked':'Pick both'});
  document.querySelectorAll('[data-mw]').forEach(b=>b.setAttribute('aria-pressed',st.w.includes(+b.dataset.mw)));
  document.querySelectorAll('[data-mh]').forEach(b=>{const[i,j]=b.dataset.mh.split(',');b.setAttribute('aria-pressed',st.h[i]==j)});
  $('pTray').textContent=st.p.length?'Your picks: '+ALL.filter(a=>st.p.includes(a.id)).map(a=>a.id).join(', '):'No picks yet. M is a minimap, B is an expanded map.';
  if(!$('pOut').hidden)$('pOut').value=text();
  try{localStorage.setItem(KEY,JSON.stringify(st))}catch{}};
const flip=(a,x)=>a.includes(x)?a.filter(y=>y!=x):[...a,x];
let at=0;
const big=i=>{at=(i+ALL.length)%ALL.length;const a=ALL[at];$('pF').innerHTML=a.h;$('pN').textContent=`${a.id}. ${a.n}, ${a.k}`;$('pP').dataset.mp=a.id;show();if(!$('pBig').open)$('pBig').showModal()};
document.addEventListener('click',e=>{
  const b=e.target.closest('[data-mp],[data-both],[data-mset],[data-mw],[data-mh],[data-mg]');if(!b)return;const d=b.dataset;
  if(d.mg)return big(ALL.findIndex(a=>a.id==d.mg));
  if(d.mp)st.p=flip(st.p,d.mp);
  if(d.both){const q=['M'+d.both,'B'+d.both];st.p=q.every(x=>st.p.includes(x))?st.p.filter(x=>!q.includes(x)):[...new Set([...st.p,...q])]}
  if(d.mset)st.p=[...new Set([...st.p,...SETS[d.mset][2]])];
  if(d.mw)st.w=flip(st.w,+d.mw);
  if(d.mh){const[i,j]=d.mh.split(',').map(Number);st.h=st.h.map((x,k)=>k==i?j:x)}
  show()});
$('pL').onclick=()=>big(at-1);$('pR').onclick=()=>big(at+1);$('pX').onclick=()=>$('pBig').close();
$('pBig').addEventListener('keydown',e=>{if(e.key=='ArrowLeft')big(at-1);if(e.key=='ArrowRight')big(at+1)});
$('pClear').onclick=()=>{st.p=[];show()};
$('pCopy').onclick=async()=>{let ok=true;try{await navigator.clipboard.writeText(text())}catch{ok=false}
  $('pOut').hidden=ok;if(!ok){$('pOut').value=text();$('pOut').select()}
  $('pCopy').textContent=ok?'Copied':'Copy the text below';setTimeout(()=>$('pCopy').textContent='Copy my picks',2500)};
show();
if(/^#(maps|menus|look|[MBTES]\d+)$/.test(location.hash))$(location.hash.slice(1))?.scrollIntoView();
}
