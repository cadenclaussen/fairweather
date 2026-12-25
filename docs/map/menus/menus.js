// The menu options on the map page: 12 title screens, 12 Esc screens and 8 settings screens.
{
const $=i=>document.getElementById(i);
const bg=(n,c='',st='')=>`<img class="bg ${c}" loading="lazy" alt="" src="menus/${n}.jpg" style="${st}">`;
const sh=g=>`<div class="sh" style="background:${g}"></div>`;
const spans=a=>a.map(x=>`<span>${x}</span>`).join('');
const list=(a,st,c='')=>`<div class="l ${c}" style="${st}">${spans(a)}</div>`;
const row=(a,st)=>`<div class="h" style="${st}">${spans(a)}</div>`;
const title=(st,t='Fairweather')=>`<div class="t" style="${st}">${t}</div>`;
const HP='<div class="hp"></div>';
const MAIN=['Continue','New game','Settings','Quit'],ESC=['Resume','Settings','Restart the day','Quit to title'];
const set=(a,st)=>`<div class="set" style="${st}">${a.map(([n,v])=>`<div><span>${n}</span>${typeof v=='number'?`<u style="--v:${v}%"></u>`:`<em>${v}</em>`}</div>`).join('')}</div>`;
const LEFT='linear-gradient(90deg,rgba(6,9,16,.82),rgba(6,9,16,0) 62%)',LOW='linear-gradient(0deg,rgba(6,9,16,.85),rgba(6,9,16,0) 62%)';
const PEAK='polygon(0 43%,4% 43%,8% 51%,9% 58%,14% 55%,17% 60%,23% 54%,25% 58%,28% 51.5%,31% 51%,35% 45%,37% 37.5%,38.5% 31%,40% 29.5%,42% 29%,43% 29.8%,45% 28.8%,46.3% 29.7%,48% 22%,50% 18.3%,52% 21%,55% 27%,57.7% 28.7%,59.5% 32.3%,62% 31%,65% 33.5%,69% 32%,71% 36%,75% 39.5%,78% 41%,81.5% 45.5%,84% 48%,90% 44.5%,93% 46%,100% 44%,100% 100%,0 100%)';
const day=(n,p,w)=>`<div style="position:relative;overflow:hidden;background:#10151d;${w?'outline:.35cqw solid #f3ede2;outline-offset:-.35cqw':''}">${p?`<img loading="lazy" alt="" src="menus/${p}.jpg" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;max-width:none">`:''}<span class="sf" style="position:absolute;left:8%;bottom:4%;font-size:3cqw;text-shadow:0 .1cqw .8cqw #000;${p?'':'opacity:.4'}">Day ${n}</span></div>`;
const tally=[0,1,2].map(i=>`<path d="M${20+i*22} ${12+i*2}l${-3+i*2} 62" />`).join('');
const dial=(n,v)=>`<div style="text-align:center"><svg viewBox="0 0 100 100" style="width:100%;display:block"><circle cx="50" cy="50" r="46" fill="#15181b" stroke="#5b6064" stroke-width="4"/>${[...Array(11)].map((_,i)=>`<path d="M50 12v8" stroke="#ece7d8" stroke-width="2.4" transform="rotate(${-130+i*26} 50 50)"/>`).join('')}<path d="M50 58L50 20" stroke="#ffb648" stroke-width="4" stroke-linecap="round" transform="rotate(${-130+v*2.6} 50 50)"/><circle cx="50" cy="50" r="6" fill="#ece7d8"/></svg><span style="font-size:2cqw">${n}</span></div>`;

// id, name, what it is, the catch or the work, the picture
const T=[
['T1','Golden valley','The view from the tail in warm light, with the title low on the left. The closest to what the prototype has now.','Easy to build.',
 bg('day_tail_view')+sh(LOW)+title('left:6%;bottom:33%')+row(MAIN,'left:6.4%;bottom:16%')],
['T2','The camp at dusk','The wreck and the fire, already burning. Choosing Continue could move straight into the game with no cut.','Easy to build. The move into the game is some work.',
 bg('dusk_west')+sh('linear-gradient(180deg,rgba(6,9,16,.55),transparent 45%,rgba(6,9,16,.7))')+title('left:0;right:0;text-align:center;top:13%')+row(MAIN,'left:0;right:0;justify-content:center;bottom:9%')],
['T3','Behind the mountain','The title stands in the sky and the peak cuts in front of it, so the mountain is bigger than the name.','Some work: the letters have to sit inside the 3D world.',
 bg('sunset_peak')+title('left:0;right:0;text-align:center;top:14%;font-size:calc(15cqw*var(--tk))')+bg('sunset_peak','',`clip-path:${PEAK}`)+sh('linear-gradient(0deg,rgba(6,9,16,.8),transparent 42%)')+row(MAIN,'left:0;right:0;justify-content:center;bottom:9%')],
['T4','By the fire','Close to the flames, with the menu in the dark beside them. It feels safe, which the rest of the game does not.','Easy to build. The fire already moves.',
 bg('fire_4_close','','object-position:0 50%')+sh('linear-gradient(270deg,rgba(6,7,10,.92) 22%,rgba(6,7,10,0) 62%)')+title('right:5%;top:25%;font-size:calc(6.6cqw*var(--tk))')+list(MAIN,'right:5%;top:46%;text-align:right','nl')],
['T5','A light across the lake','Night, a small title, and every few seconds a light blinks on the far shore. Nobody explains it. On the first night the player finds out it is real.','Easy to build.',
 bg('lake','','filter:brightness(1.35)')+'<div class="star" style="left:57%;top:36%"></div>'+title('left:6%;top:11%;font-size:calc(6.4cqw*var(--tk))')+list(MAIN,'left:6%;bottom:11%')],
['T6','Frost creeps in','The screen freezes over while you wait. In the game, moving the mouse would clear it. It teaches the cold before the game starts.','Easy to build. The frost already exists.',
 bg('cold_1_warmth_55','crop')+bg('cold_1_warmth_35','crop f1')+bg('cold_1_warmth_00','crop f2')+sh('radial-gradient(rgba(6,9,16,.62),rgba(6,9,16,.12) 70%)')+title('left:0;right:0;text-align:center;top:26%')+row(MAIN,'left:0;right:0;justify-content:center;top:54%')],
['T7','The sun goes down','The longer you stay on the menu, the later it gets: gold, then pink, then dark. The prettiest moment is just before the cold.','Easy to build. The sun already moves.',
 bg('gold_lake')+bg('sunset_lake','f1')+bg('dusk_lake','f2')+bg('lake','f3')+sh('linear-gradient(0deg,rgba(6,9,16,.72),transparent 55%)')+title('left:0;right:0;text-align:center;top:50%')+row(MAIN,'left:0;right:0;justify-content:center;bottom:12%')],
['T8','The flight sheet','Tomas’s paperwork on a clipboard, with the menu as boxes to tick. It says there are no passengers, because Wren was never on the list.','Easy to build. New players will not get the clue, which is the point.',
 bg('day_heli_cabin','','filter:blur(.5cqw) brightness(.45);transform:scale(1.04)')+`<div class="paper" style="left:27%;top:7%;width:46%;height:98%;padding:6cqw 4cqw 0;transform:rotate(-1.2deg)"><div style="position:absolute;left:37%;top:-1.2cqw;width:26%;height:3.6cqw;background:#8d9296;border-radius:.6cqw"></div><div class="t" style="font-size:calc(6cqw*var(--tk))">Fairweather</div><div class="s" style="border-block:.15cqw solid #77745f;margin:1.6cqw 0 1.8cqw;padding:.9cqw 0;display:grid;grid-template-columns:1fr 1.4fr;gap:.2cqw 1cqw"><span>Pilot</span><b>Tomas</b><span>Cargo</span><b>1 sealed case</b><span>Passengers</span><b>None</b></div><div style="font-size:2.5cqw;font-weight:600;display:grid;gap:1cqw">${MAIN.map((x,i)=>`<span><i style="display:inline-block;width:2cqw;height:2cqw;border:.2cqw solid #2a2a24;margin-right:1.2cqw;vertical-align:-.3cqw;font:700 2.4cqw/1.4cqw sans-serif;text-align:center">${i?'':'×'}</i>${x}</span>`).join('')}</div></div>`],
['T9','The valley map','The real valley as a paper map. The title is printed on it like a place name.','Easy to build. It shows the shape of the valley before the player has seen it.',
 `<div class="sh" style="background:#e6ddbf"></div>`+bg('map','','filter:sepia(.75) saturate(.65) contrast(.85) brightness(1.12);object-position:50% 45%;opacity:.8')+sh('linear-gradient(90deg,#e6ddbf 24%,rgba(230,221,191,0) 58%)')+`<div style="left:6%;top:18%;color:#27302b">${title('font-size:calc(7.6cqw*var(--tk))')}<div class="l" style="margin-top:4cqw">${spans(MAIN)}</div></div>`],
['T10','Five days','Five tall windows, one for each day. A day gets its picture when you reach it, and you can go back and replay it.','Some work: needs saving, and a picture of each day.',
 `<div class="sh" style="display:grid;grid-template-columns:repeat(5,1fr);gap:.5cqw;inset:27% 5% 19%">${day(1,'dusk_west')}${day(2,'day_lake')}${day(3,'day_meadow',1)}${day(4)}${day(5)}</div>`+title('left:5%;top:9%;font-size:calc(6.6cqw*var(--tk))')+row(['Continue day 3','New game','Settings','Quit'],'left:5%;bottom:8%;font-size:2.2cqw')],
['T11','One strip of light','Black, with one thin slice of the valley and the name. No menu until you press a key.','Easiest of all.',
 `<div style="left:0;right:0;top:36%;height:21%;overflow:hidden"><img loading="lazy" alt="" src="menus/gold_lake.jpg" style="width:100%;display:block;margin-top:-6%;max-width:none"></div>`+title('left:0;right:0;text-align:center;top:15%;font-size:calc(6.6cqw*var(--tk))')+'<div class="s" style="left:0;right:0;text-align:center;bottom:20%;opacity:.8">Press any key</div>'],
['T12','The forecast','A weather report, because of the name. Days you have not reached are unknown, and the nicest weather is the worst news.','Easy to build. Continue is simply today.',
 bg('gold_peak')+sh('linear-gradient(0deg,rgba(6,9,16,.88) 12%,rgba(6,9,16,.1) 75%)')+title('left:6%;top:12%;font-size:calc(7.4cqw*var(--tk))')+`<div style="left:6%;right:6%;bottom:21%;display:grid;grid-template-columns:repeat(5,1fr);gap:2cqw">${[['Day 1','Clear, still'],['Day 2','Clear, still'],['Today','Perfect'],['Day 4','Unknown'],['Day 5','Rescue']].map(([a,b],i)=>`<div style="border-top:.25cqw solid ${i==2?'#ffd28a':'rgba(243,237,226,.45)'};padding-top:1cqw;opacity:${i==3?.65:1}"><b class="sf" style="font-size:3cqw;font-weight:400;display:block">${a}</b><span class="s">${b}</span></div>`).join('')}</div>`+row(MAIN,'left:6%;bottom:8%;font-size:2.3cqw')]];

const E=[
['E1','Quiet list','The game dims on one side and four words appear. Nothing else.','Easiest, and never in the way.',
 bg('gold_west')+sh(LEFT)+list(ESC,'left:6%;top:32%')+HP],
['E2','Out of focus','The view blurs, like eyes losing focus, with the menu in the middle.','Easy to build. Common in other games.',
 bg('sunset_west','','filter:blur(.9cqw) brightness(.6);transform:scale(1.05)')+'<div class="sf" style="left:0;right:0;top:20%;text-align:center;font-size:5cqw">Paused</div>'+list(ESC,'left:0;right:0;top:42%;text-align:center','nl')],
['E3','Frosted window','The whole view frosts over and the menu sits in a patch that has been wiped clear.','Easy to build. The frost already exists. It must not look like Wren is freezing.',
 bg('cold_1_warmth_00','crop')+sh('radial-gradient(ellipse 34% 46% at 50% 50%,rgba(16,24,34,.86) 55%,rgba(16,24,34,0))')+list(ESC,'left:0;right:0;top:32%;text-align:center','nl')],
['E4','Film bars','The black bars from the cutscenes slide in and the menu sits in the lower one. The view stays completely clear.','Easy to build. The bars already exist.',
 bg('dusk_west')+'<div style="left:0;right:0;top:0;height:13%;background:#000"></div><div style="left:0;right:0;bottom:0;height:13%;background:#000"></div>'+row(ESC,'left:0;right:0;bottom:3.7%;justify-content:center;font-size:2.4cqw')],
['E5','Wren’s notebook','He opens a notebook: what he is doing on the left, the menu on the right, and the photo of Ines tucked in as something to look at.','Some work: someone has to write the notes.',
 bg('dusk_west','','filter:brightness(.4)')+`<div class="paper" style="left:14%;top:12%;width:72%;height:76%;display:grid;grid-template-columns:1fr 1fr;border-radius:.6cqw;transform:rotate(-.8deg)"><div class="hand" style="padding:4cqw 3cqw;border-right:.2cqw solid #b9b08d"><b style="font-size:4.8cqw">Day 1</b><br>Tomas’s leg is bandaged.<br>Need wood before dark.<br>Five branches should do it.</div><div class="hand" style="padding:4cqw 4cqw;display:grid;align-content:start;gap:1.2cqw;font-size:4cqw">${spans(['Resume','Look at the photo','Settings','Restart the day','Quit'])}</div></div>`],
['E6','Look at the map','Esc unfolds the paper map with the wreck marked and the menu beside it.','Some work, and it makes finding your way easier. That may be more help than you want to give.',
 `<div class="sh" style="background:#20241f"></div><div class="paper" style="left:5%;top:6%;height:88%;aspect-ratio:1200/1040"><img loading="lazy" alt="" src="menus/map.jpg" style="width:100%;height:100%;display:block;filter:sepia(.75) saturate(.65) contrast(.85) brightness(1.12)"><span style="position:absolute;left:50%;top:78.8%;width:2.2cqw;height:2.2cqw;margin:-1.1cqw;border:.5cqw solid #1d2422;border-radius:50%;background:#f7f1dc"></span><span class="hand" style="position:absolute;left:53%;top:75.5%;font-weight:700;color:#1d2422;background:rgba(235,227,198,.85);padding:0 .8cqw">Wreck</span></div>`+list(ESC,'left:69%;top:32%;font-size:2.4cqw')],
['E7','The colour drains','The picture turns grey and stops. When you resume, the colour comes back first.','Easy to build. It says “stopped” with no effects or boxes.',
 bg('gold_lake','','filter:grayscale(1) brightness(.62)')+list(ESC,'right:7%;bottom:15%;text-align:right','nl')+HP],
['E8','Scratched into the wreck','Yellow metal with one scratch for every day survived. The menu is painted on like a warning label.','Easy to build. A nice small reward each day.',
 `<div class="sh" style="background:linear-gradient(160deg,#d59a1c,#b87c12 55%,#8a5a0c)"></div><div style="left:0;right:0;top:15%;height:.25cqw;background:rgba(60,36,4,.45)"></div><div style="left:51%;top:0;bottom:0;width:.25cqw;background:rgba(60,36,4,.45)"></div>${[...Array(14)].map((_,i)=>`<i style="left:${2+i*7.2}%;top:11%;width:1cqw;height:1cqw;border-radius:50%;background:#a06c10;box-shadow:inset .15cqw .15cqw .2cqw rgba(50,30,0,.6)"></i>`).join('')}<svg viewBox="0 0 100 90" style="left:9%;top:25%;width:34%" fill="none" stroke-linecap="round"><g stroke="#4d3205" stroke-width="3.4">${tally}</g><g stroke="#f2ead6" stroke-width="1.5">${tally}</g></svg><div class="sf" style="left:10%;top:80%;font-size:3.4cqw;color:#2b1c03">Day 3</div>`+`<div class="l nl" style="left:57%;top:33%;color:#241802;font-size:3cqw">${spans(ESC)}</div>`],
['E9','Small corner','A few words just above the health bar. The rest of the screen is untouched.','Easy to build. Good for screenshots, but easy to miss.',
 bg('day_lake')+sh('radial-gradient(ellipse 55% 80% at 0 100%,rgba(6,9,16,.85),rgba(6,9,16,0))')+list(ESC,'left:3%;bottom:11%;font-size:2.3cqw;gap:.6cqw')+HP],
['E10','One line','A single line of text. Everything is one key press.','Easiest of all. The mouse is not used.',
 bg('west')+sh('rgba(6,9,16,.35)')+`<div class="sf" style="left:0;right:0;top:44%;text-align:center;font-size:3.6cqw">Paused</div><div class="s" style="left:0;right:0;top:54%;text-align:center"><b>Esc</b> resume &nbsp; <b>S</b> settings &nbsp; <b>R</b> restart the day &nbsp; <b>Q</b> quit</div>`],
['E11','The day and the goal','The day in large letters, with what you were doing under it. Helpful when you come back after a week.','Easy to build. The goals are already written.',
 bg('sunset_lake')+sh('linear-gradient(0deg,rgba(6,9,16,.75),rgba(6,9,16,.4))')+'<div class="sf" style="left:6%;top:15%;font-size:10cqw;line-height:1">Day 1</div><div class="sf" style="left:6.4%;top:37%;font-size:3.2cqw">Light the fire before dark</div>'+row(ESC,'left:6.4%;bottom:13%')+HP],
['E12','Look into the fire','If you pause beside a lit fire, the view settles on the flames. Anywhere else you get a plain pause.','Some work, and it needs a second screen from this list for everywhere else.',
 bg('fire_4_close')+sh(LOW)+row(ESC,'left:0;right:0;bottom:9%;justify-content:center')]];

const BASIC=[['Mouse speed',45],['Brightness',60],['Sound',80],['Music',55],['Subtitles','Large'],['Picture quality','Balanced']];
const S=[
['S1','One plain page','Everything in one list. No tabs, because there is not enough to need them.','Easiest to build and use.',
 bg('sunset_west')+sh('rgba(6,9,16,.72)')+'<div class="sf" style="left:14%;top:10%;font-size:5cqw">Settings</div>'+set(BASIC,'left:14%;right:14%;top:29%')+'<div class="s" style="left:14%;bottom:7%"><b>Esc</b> back</div>'],
['S2','Three tabs','Picture, Sound and Controls across the top.','Easy to build. Better if the list grows.',
 bg('gold_lake')+sh('rgba(6,9,16,.72)')+row(['Picture','Sound','Controls'],'left:14%;top:14%;font-size:3.2cqw')+'<div style="left:14%;top:24%;width:10.5%;height:.35cqw;background:#ffd28a"></div>'+set([['Brightness',60],['Picture quality','Balanced'],['View width',40],['Head movement','Low'],['Full screen','On']],'left:14%;right:14%;top:34%')],
['S3','List on the side','The Esc menu stays where it is, and the settings open next to it. You never lose your place.','Easy to build. Goes well with E1.',
 bg('gold_west')+sh('linear-gradient(90deg,rgba(6,9,16,.88) 70%,rgba(6,9,16,.35))')+list(['Settings','Resume','Restart the day','Quit to title'],'left:6%;top:30%;font-size:2.3cqw')+set(BASIC,'left:40%;right:22%;top:21%')],
['S4','See it as you change it','Half the screen stays the game, so you see what each change does. Try the brightness slider: it works here.','Some work, but the most useful one for a game with nights this dark.',
 bg('west','live','filter:brightness(1.4)')+'<div style="left:0;top:0;bottom:0;width:44%;background:rgba(10,14,21,.95)"></div><div class="sf" style="left:4%;top:9%;font-size:4.6cqw">Settings</div><label class="s" style="left:4%;top:27%;width:36%">Brightness<input class="lum" type="range" min="40" max="260" value="140" style="width:100%;display:block;margin-top:.6cqw;height:44px;accent-color:#ffd28a"></label>'+set(BASIC.filter(x=>x[0]!='Brightness'),'left:4%;width:36%;top:49%;font-size:2cqw;gap:1.2cqw')],
['S5','Pilot’s checklist','Settings as a checklist on Tomas’s clipboard, with dotted lines from each name to its value.','Easy to build. Made to go with T8.',
 bg('day_heli_cabin','','filter:blur(.5cqw) brightness(.45);transform:scale(1.04)')+`<div class="paper" style="left:23%;top:7%;width:54%;height:98%;padding:5cqw 4cqw 0;transform:rotate(.8deg)"><div style="position:absolute;left:39%;top:-1.2cqw;width:22%;height:3.6cqw;background:#8d9296;border-radius:.6cqw"></div><b style="font-size:3.4cqw">Before flight</b><div style="font-size:2.3cqw;display:grid;gap:1.35cqw;margin-top:2cqw">${[['Mouse speed','45'],['Brightness','60'],['Sound','80'],['Music','55'],['Subtitles','Large'],['Picture quality','Balanced'],['Full screen','On']].map(([a,b])=>`<span style="display:flex;gap:1cqw;align-items:baseline">${a}<i style="flex:1;border-bottom:.25cqw dotted #77745f"></i><b>${b}</b></span>`).join('')}</div></div>`],
['S6','Helicopter dials','Each setting is a gauge from the cockpit. You would drag to turn the needle.','More work, and slower to use than a slider. The most fun to look at.',
 `<div class="sh" style="background:linear-gradient(#34383b,#202326)"></div><div style="left:9%;right:9%;top:13%;display:grid;grid-template-columns:repeat(4,1fr);gap:3.4cqw">${[['Mouse speed',45],['Brightness',60],['Sound',80],['Music',55]].map(x=>dial(...x)).join('')}</div>`+set([['Subtitles','Large'],['Picture quality','Balanced'],['Full screen','On']],'left:16%;right:16%;top:63%')],
['S7','One at a time','One setting fills the screen. Left and right change it, up and down move to the next.','Easy to build, and works with a controller. Slow if you want to change several.',
 bg('dusk_lake')+sh('rgba(6,9,16,.35)')+'<div class="s" style="left:0;right:0;top:24%;text-align:center;opacity:.8">Mouse speed</div><div class="sf" style="left:0;right:0;top:35%;text-align:center;font-size:5.4cqw">Brightness</div>'+set([['',60]],'left:-13%;right:37%;top:55%')+'<div class="s" style="left:0;right:0;top:67%;text-align:center;opacity:.8">Sound</div>'],
['S8','Three choices','Pick how it should look and get on with it. The sliders are behind “More”.','Easy to build. Useful because the full picture runs at 45 to 50 frames a second on your laptop.',
 bg('gold_peak')+sh('rgba(6,9,16,.66)')+`<div class="sf" style="left:9%;top:12%;font-size:4.6cqw">How should it look?</div><div style="left:9%;right:9%;top:31%;display:grid;grid-template-columns:repeat(3,1fr);gap:2cqw">${[['Smooth','Fewer trees and shadows, more frames'],['Balanced','What we play with now'],['Beautiful','Everything on, for fast computers']].map(([a,b],i)=>`<div style="padding:2.4cqw 2cqw;min-height:19cqw;border-radius:.6cqw;${i==1?'background:#f3ede2;color:#141a22':'background:rgba(243,237,226,.14)'}"><b class="sf" style="font-size:3.4cqw;font-weight:400;display:block;margin-bottom:.8cqw">${a}</b><span class="s">${b}</span></div>`).join('')}</div>`+row(['More','Back'],'left:9%;bottom:10%')]];

const SETS=[
['Beauty is the warning','The menu does what the game does. This is the set I would choose.',['T7','E3','S4']],
['Quiet','The plainest set, and the fastest to build.',['T1','E1','S3']],
['Things from the story','Paper, a notebook and a clipboard instead of menus.',['T8','E5','S5']],
['Straight into the game','The menu is the camp, and pausing looks like a cutscene.',['T2','E4','S1']]];
const FONTS=[
['Old book','"Iowan Old Style",Palatino,Georgia,serif',400,'-.01em','none',1],
['Trail sign','"National Park","Trebuchet MS",sans-serif',700,'0','none',.98],
['Thin and wide','"Josefin Sans","Avenir Next",sans-serif',300,'.14em','uppercase',.68],
['Carved','Cinzel,Palatino,serif',500,'.02em','uppercase',.78],
['Stencil','"Stardos Stencil",Rockwell,serif',700,'0','uppercase',.78],
['Handwritten','Caveat,"Bradley Hand",cursive',600,'0','none',1.2]];
const WANT=['Mouse speed','Flip up and down','View width','Brightness','Sound','Music','Subtitle size','Picture quality','Full screen','Less head movement','Hold or press to crouch','Bars for warmth and food','Change the keys'];

const ALL=[...T,...E,...S],KEY='fairweather-menus';
let st={p:[],f:0,w:['Mouse speed','Brightness','Sound','Music','Subtitle size','Picture quality']};
try{st={...st,...JSON.parse(localStorage.getItem(KEY)||'{}')}}catch{}
const card=([id,n,d,c,h])=>`<div class="card" id="${id}"><div class="fr" data-big="${id}">${h}</div><div class="cap"><div><b>${id}. ${n}</b><p>${d}</p><p class="c">${c}</p></div><button data-pick="${id}" aria-label="Pick ${id}, ${n}">Pick</button></div></div>`;
$('mT').innerHTML=T.map(card).join('');$('mE').innerHTML=E.map(card).join('');$('mS').innerHTML=S.map(card).join('');
$('mSets').innerHTML=SETS.map(([n,d,p],i)=>`<div><b>${n}</b><p>${d} ${p.join(', ')}.</p><button data-set="${i}">Pick this set</button></div>`).join('');
$('mFonts').innerHTML=FONTS.map((f,i)=>`<button data-font="${i}" aria-label="${f[0]} lettering" style='font-family:${f[1]};font-weight:${f[2]};text-transform:${f[4]}'>${f[0]}</button>`).join('');
$('mWant').innerHTML=WANT.map((w,i)=>`<button data-want="${i}">${w}</button>`).join('');
const text=()=>{const by=k=>ALL.filter(a=>a[0][0]==k&&st.p.includes(a[0])).map(a=>`${a[0]} ${a[1]}`).join(', ')||'none yet';
  return`Fairweather menu picks\nTitle screen: ${by('T')}\nEsc screen: ${by('E')}\nSettings screen: ${by('S')}\nLettering: ${FONTS[st.f][0]}\nSettings to include: ${WANT.filter(w=>st.w.includes(w)).join(', ')||'none yet'}`};
const show=()=>{
  const f=FONTS[st.f]||FONTS[0];
  for(const el of[$('menus'),$('big')])['--tf','--tw','--ts','--tt','--tk'].forEach((v,i)=>el.style.setProperty(v,f[i+1]));
  document.querySelectorAll('[data-pick]').forEach(b=>{const on=st.p.includes(b.dataset.pick);b.setAttribute('aria-pressed',on);b.textContent=on?'Picked':'Pick'});
  document.querySelectorAll('[data-font]').forEach(b=>b.setAttribute('aria-pressed',+b.dataset.font==st.f));
  document.querySelectorAll('[data-want]').forEach(b=>b.setAttribute('aria-pressed',st.w.includes(WANT[b.dataset.want])));
  $('mTray').textContent=st.p.length?'Your picks: '+ALL.filter(a=>st.p.includes(a[0])).map(a=>a[0]).join(', '):'No picks yet. You can pick more than one of each.';
  if(!$('mOut').hidden)$('mOut').value=text();
  try{localStorage.setItem(KEY,JSON.stringify(st))}catch{}};
const flip=(a,x)=>a.includes(x)?a.filter(y=>y!=x):[...a,x];
let at=0;
const big=i=>{at=(i+ALL.length)%ALL.length;const a=ALL[at];$('bigF').innerHTML=a[4];$('bigN').textContent=`${a[0]}. ${a[1]}`;$('bigP').dataset.pick=a[0];show();if(!$('big').open)$('big').showModal()};
document.addEventListener('click',e=>{
  const b=e.target.closest('#menus [data-pick],#big [data-pick],[data-set],[data-font],[data-want],[data-big]');
  if(!b||e.target.closest('label'))return;const d=b.dataset;
  if(d.big)return big(ALL.findIndex(a=>a[0]==d.big));
  if(d.pick)st.p=flip(st.p,d.pick);
  if(d.set)st.p=[...new Set([...st.p,...SETS[d.set][2]])];
  if(d.font)st.f=+d.font;
  if(d.want)st.w=flip(st.w,WANT[d.want]);
  show()});
document.addEventListener('input',e=>{if(e.target.matches('.lum'))e.target.closest('.fr').querySelector('.live').style.filter=`brightness(${e.target.value/100})`});
$('bigL').onclick=()=>big(at-1);$('bigR').onclick=()=>big(at+1);$('bigX').onclick=()=>$('big').close();
$('big').addEventListener('keydown',e=>{if(e.target.matches('input'))return;if(e.key=='ArrowLeft')big(at-1);if(e.key=='ArrowRight')big(at+1)});
$('mClear').onclick=()=>{st.p=[];show()};
$('mCopy').onclick=async()=>{let ok=true;try{await navigator.clipboard.writeText(text())}catch{ok=false}
  $('mOut').hidden=ok;if(!ok){$('mOut').value=text();$('mOut').select()}
  $('mCopy').textContent=ok?'Copied':'Copy the text below';setTimeout(()=>$('mCopy').textContent='Copy my picks',2500)};
show();
if(/^#(menus|[TES]\d+)$/.test(location.hash))$(location.hash.slice(1))?.scrollIntoView();
}
