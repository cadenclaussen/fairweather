// The options for the goal icon on the map page: 10 icons, each on the strip and on the paper map.
{
const $=i=>document.getElementById(i);
// f: the colour, o: the dark or light edge round it. Each icon is about 28 high, with its middle at 0.
const edge=(d,f,o,w=4)=>`<path d="${d}" fill="${f}" stroke="${o}" stroke-width="${w}" paint-order="stroke" stroke-linejoin="round"/>`;
const line=(d,f,o,w=3)=>`<path d="${d}" fill="none" stroke="${o}" stroke-width="${w+3.5}" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${f}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const boot='M-3.6-7C-3.6-11 3.4-11 3.6-6.5C3.8-3 2.6-1 2.4 1.5H-2.4C-2.6-1-3.6-3-3.6-7ZM-2.3 3.4H2.4C3.4 8.6-3 8.8-2.3 3.4Z';
const kit=(f,o)=>line('M-5-7V-10.5H5V-7',f,o,2.4)+edge('M-12-7H12V10H-12Z',f,o)+`<path d="M0-3.5V6.5M-5 1.5H5" stroke="${o}" stroke-width="3"/>`;
const branch=(f,o)=>line('M-11 8L11-7M-2 2L-3-7M4-2L10 3',f,o,3.2);
const radio=(f,o)=>line('M-4-6V-14',f,o,2.4)+edge('M-7-6H7V13H-7Z',f,o)+`<path d="M-3.5-2H3.5M-3.5 1.5H3.5M-3.5 5H3.5" stroke="${o}" stroke-width="2"/>`;
const bed=(f,o)=>edge('M-13 8V-1C-13-4-6-4-6-1H9C12-1 13 1 13 3V8Z',f,o)+line('M2-6H8L2-12H8',f,o,1.8);
const G=[
['Diamond','A solid diamond with a small hole. Nothing else on the strip or the map has corners like it.','Very clear, and it stays clear when it is tiny.',(f,o)=>`<path d="M0-14L11 0 0 14-11 0ZM0-4.5L-3.8 0 0 4.5 3.8 0Z" fill="${f}" fill-rule="evenodd" stroke="${o}" stroke-width="4" paint-order="stroke" stroke-linejoin="round"/>`],
['Map pin','The pin everyone knows from maps on a phone. The point touches the exact spot.','Understood at once, but it feels modern for a paper map.',(f,o)=>`<path d="M0 14C-4 6-10 2-10-5A10 10 0 0 1 10-5C10 2 4 6 0 14ZM0-9A4 4 0 1 0 .01-9Z" fill="${f}" fill-rule="evenodd" stroke="${o}" stroke-width="4" paint-order="stroke" stroke-linejoin="round"/>`],
['Pointing down','A bold arrow that points down at the place.','Says “here” in the plainest way. On the map it could be mistaken for your own arrow.',(f,o)=>edge('M-4-13H4V-1H11L0 13-11-1H-4Z',f,o)],
['Guiding star','A thin star with four points, like one bright star to walk towards.','The prettiest, and it goes with the Carved lettering. It looks a little like a compass.',(f,o)=>edge('M0-16C1.4-4 4-1.4 14 0C4 1.4 1.4 4 0 16C-1.4 4-4 1.4-14 0C-4-1.4-1.4-4 0-16Z',f,o)],
['Pencil circle','A rough circle drawn twice around the spot, the way the lookouts circled the meadow on their map.','Fits the story best. It is close to the ring you have now, but looks drawn by a person.',(f,o)=>line('M9-10C-2-17-15-9-13 2C-11 14 9 15 13 4C16-6 6-14-4-12C-13-9-15 5-6 11',f,o,2.4)],
['Bullseye','A ring with a solid dot in the middle.','The smallest change from now, and stronger. It could be taken for a found place.',(f,o)=>line('M0-12A12 12 0 1 0 .01-12Z',f,o,3)+edge('M0-4.6A4.6 4.6 0 1 0 .01-4.6Z',f,o,2)],
['Boot prints','Two boot prints: go here.','Warm and easy to understand. The shapes are small, so it is harder to see quickly.',(f,o)=>`<g transform="translate(-5.4 3.4) rotate(-8) scale(1.12)">${edge(boot,f,o,3.4)}</g><g transform="translate(5.6 -3.6) rotate(8) scale(1.12)">${edge(boot,f,o,3.4)}</g>`],
['Stone pile','Three stacked stones, which walkers build to mark a path.','Belongs in the mountains more than any other. Some players may not know what it is.',(f,o)=>edge('M-12 9C-13 4-8 3 0 3.4C9 3 13 5 12 9C11 13-11 13-12 9Z',f,o)+edge('M-8 0C-9-4-4-5 1-4.6C7-5 9-3 8 0C7 3-7 3-8 0Z',f,o)+edge('M-4.6-8C-5-12-1-13 1-12.6C5-12 5.4-9 4.6-7.6C3-5-4-5-4.6-8Z',f,o)],
['Double arrow','Two chevrons that drop down towards the spot. In the game they could move gently.','Easy to see because it can move. It feels more like an action game.',(f,o)=>line('M-10-11L0-2 10-11',f,o,4)+line('M-10 1L0 10 10 1',f,o,4)],
['The thing itself','The icon changes with the goal: the medical kit, a branch, the radio, the blanket.','The most helpful, because it tells you what to look for. Some work: every new goal needs its own icon.',kit,[kit,branch,radio,bed]]];
// name, colour on the strip, and a darker one on the paper
const COL=[['Gold','#ffd28a','#a8660c'],['Orange, as now','#ffb648','#c4661a'],['White','#ffffff','#33271a'],['Mint','#8fe3c0','#14705a']];
const DARK='rgba(6,9,16,.85)',PAPER='#efe6c8',KEY='fairweather-goal';
let st={p:[],c:0};try{st={...st,...JSON.parse(localStorage.getItem(KEY)||'{}')}}catch{}
const flame=(x,y,f,o,k=1)=>`<path transform="translate(${x} ${y}) scale(${k})" d="M0-15C2-8 9-5 9 3A9 9 0 0 1-9 3C-9-1-6-3-5-7-3-5-2-4-2-2 1-5 1-10 0-15Z" fill="${f}" stroke="${o}" stroke-width="4" paint-order="stroke"/>`;
const flag=(x,y,f,o)=>`<path d="M${x} ${y+10}V${y-10}L${x+13} ${y-5} ${x} ${y}" fill="${f}" stroke="${o}" stroke-width="1.6"/>`;
const cz=(x,y,t,s)=>`<text x="${x}" y="${y}" text-anchor="middle" style="font:600 ${s}px Cinzel,Palatino,serif;fill:#f3ede2;stroke:${DARK};stroke-width:4px;stroke-linejoin:round">${t}</text>`;
const at=(x,y,h)=>`<g transform="translate(${x} ${y})">${h}</g>`;
const top=(h,c)=>`<div class="fr"><img class="bg" loading="lazy" alt="" src="menus/day_lake.jpg" style="object-position:50% 0;transform:scale(2);transform-origin:50% 0"><div class="sh" style="background:linear-gradient(rgba(6,9,16,.5),rgba(6,9,16,0) 60%)"></div><svg class="full" viewBox="0 0 440 247.5"><path d="M10 54H430" stroke="#f3ede2" stroke-width="1.5" opacity=".6"/><path d="M214 12h12l-6 8z" fill="#f3ede2"/>${[55,165,275,385].map(x=>`<path d="M${x} 43v8" stroke="#f3ede2" stroke-width="1.5" opacity=".7"/>`).join('')}${cz(110,47,'N',25)}${cz(330,47,'NE',17)}${flame(46,72,'#ffb648',DARK,.95)}<circle cx="128" cy="72" r="5" fill="#f3ede2"/>${cz(128,97,'The camp',16)}${flag(300,72,'#7cc4e0',DARK)}${at(220,73,h(COL[c][1],DARK))}${at(396,73,h(COL[c][1],DARK))}<path d="M418 66l6 7-6 7" fill="none" stroke="${COL[c][1]}" stroke-width="2.6"/></svg></div>`;
// the paper: the land by the wreck and the meadow, at about the size it has in the game
const map=(h,c)=>`<div class="fr"><svg class="full" viewBox="0 0 440 247.5"><image href="maps/paper_big.jpg" x="-464" y="-564" width="1080" height="936"/><g style='font:700 25px Caveat,"Bradley Hand",cursive;fill:#33271a;stroke:${PAPER};stroke-width:7px;stroke-linejoin:round;paint-order:stroke'><text x="104" y="124" text-anchor="end" style="font:inherit;fill:inherit;stroke:inherit">The meadow</text><text x="96" y="183" style="font:inherit;fill:inherit;stroke:inherit">The wreck</text></g>${flame(76,174,'#c4661a',PAPER,.9)}<circle cx="117" cy="117" r="4.6" fill="#33271a"/>${flag(330,196,'#7d4fa8','#33271a')}<path transform="translate(168 143) rotate(52)" d="M0-14L9.5 11 0 6-9.5 11Z" fill="#33271a" stroke="${PAPER}" stroke-width="4" paint-order="stroke"/>${at(262,86,h(COL[c][2],PAPER))}</svg></div>`;
const text=()=>`Fairweather goal icon\nIcon: ${G.map((g,i)=>[`G${i+1} ${g[0]}`,`G${i+1}`]).filter(x=>st.p.includes(x[1])).map(x=>x[0]).join(', ')||'none yet'}\nColour: ${COL[st.c][0]}`;
const show=()=>{
  $('gCards').innerHTML=G.map(([n,d,c,h,all],i)=>{const id=`G${i+1}`,on=st.p.includes(id);return`<div class="card" id="${id}"><div class="two">${top(h,st.c)}${map(h,st.c)}</div><div class="cap"><div><b>${id}. ${n}</b><p>${d}</p><p class="c">${c}</p>${all?`<svg viewBox="-20 -20 160 40" width="200" height="50" role="img" aria-label="Medical kit, branch, radio and blanket" style="background:#1a2530;border-radius:6px;margin-top:8px">${all.map((q,k)=>at(k*40,0,q(COL[st.c][1],DARK))).join('')}</svg>`:''}</div><button data-gp="${id}" aria-pressed="${on}" aria-label="Pick ${id}, ${n}">${on?'Picked':'Pick'}</button></div></div>`}).join('');
  $('gCol').innerHTML=COL.map((c,i)=>`<button data-gc="${i}" aria-pressed="${i==st.c}">${c[0]}</button>`).join('');
  $('gTray').textContent=st.p.length?'Your picks: '+G.map((g,i)=>`G${i+1}`).filter(x=>st.p.includes(x)).join(', '):'No picks yet.';
  if(!$('gOut').hidden)$('gOut').value=text();
  try{localStorage.setItem(KEY,JSON.stringify(st))}catch{}};
$('goal').addEventListener('click',e=>{const b=e.target.closest('[data-gp],[data-gc]');if(!b)return;const{gp,gc}=b.dataset;
  if(gp)st.p=st.p.includes(gp)?st.p.filter(x=>x!=gp):[...st.p,gp];if(gc)st.c=+gc;show();$('goal').querySelector(gp?`[data-gp=${gp}]`:`[data-gc="${gc}"]`).focus({preventScroll:true})});
$('gClear').onclick=()=>{st.p=[];show()};
$('gCopy').onclick=async()=>{let ok=true;try{await navigator.clipboard.writeText(text())}catch{ok=false}
  $('gOut').hidden=ok;if(!ok){$('gOut').value=text();$('gOut').select()}
  $('gCopy').textContent=ok?'Copied':'Copy the text below';setTimeout(()=>$('gCopy').textContent='Copy my pick',2500)};
show();
if(/^#(goal|maps|menus|look|sounds|[GMBTESV]\d+)$/.test(location.hash))$(location.hash.slice(1))?.scrollIntoView();
}
