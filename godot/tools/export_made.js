// Exports the wreck, the stand-in Tomas and the valley's heights from the picture code in docs/map/look/source
const b64=a=>{const u=new Uint8Array(a.buffer,a.byteOffset,a.byteLength);let s='';for(let i=0;i<u.length;i+=32768)s+=String.fromCharCode(...u.subarray(i,i+32768));return btoa(s)};
const dump=(root)=>{root.updateMatrixWorld(true);const L=[];root.traverse(o=>{if(!o.isMesh||o.material.isShaderMaterial)return;const g=o.geometry.clone().applyMatrix4(o.matrixWorld),n=g.attributes.position.count,ix=g.index?Uint32Array.from(g.index.array):Uint32Array.from({length:n},(_,i)=>i);if(!g.attributes.normal)g.computeVertexNormals();const c=g.attributes.color;L.push({c:'#'+o.material.color.getHexString(),r:o.material.roughness??1,p:b64(Float32Array.from(g.attributes.position.array)),n:b64(Float32Array.from(g.attributes.normal.array)),v:c?b64(Float32Array.from(c.array)):null,i:b64(ix),count:n})});return L};
hair=()=>{};
const out={};{const s=new THREE.Scene();heliR(s);out.wreck=dump(s)}{const s=new THREE.Scene();tomas(s,{st:.0075,turn:[.10,-.1,0]});out.tomas_standin=dump(s)}
const nf=(x,y)=>hd(x,y)+fbm(x*.9,y*.9,3)*.22;
const hm=(x0,y0,n,m,st,f)=>{const a=new Float32Array(n*m);for(let j=0;j<m;j++)for(let i=0;i<n;i++)a[j*n+i]=f(x0+i*st,y0+j*st);return b64(a)};
out.near=hm(600-40,820-40,321,321,.25,nf);   // 160 m square, 0.5 m steps, centred on the wreck
out.valley=hm(0,0,601,521,2,hd);             // the whole map, 4 m steps
const pre=document.createElement('pre');pre.id='out';pre.textContent=JSON.stringify(out);document.body.append(pre);
