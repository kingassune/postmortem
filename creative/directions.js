/* Proposed visual studies. Only archival reference bytes and fixed artistic rules are used. */
const DIRECTIONS=[
 {name:'Black Ledger',key:'ledger',description:'Obsidian plates, graphite etching, a single copper seam. The record reads as a physical artifact of digital failure.'},
 {name:'Signal / Silence',key:'signal',description:'A field of encoded marks interrupted by the archive-derived fault. The source reference becomes part of the visual language.'},
 {name:'Cold Evidence',key:'evidence',description:'Silver-blue technical linework and precise registration marks. A forensic drawing treated as a museum print.'},
 {name:'Afterimage',key:'afterimage',description:'Restrained crimson and bone-white fragments, offset echoes and shadow. The interruption becomes an expressive negative space.'}
];
function directionArt(record,index){
 const h=record.fingerprint,g=archivedGeometry(h),bytes=h.match(/../g).map(x=>parseInt(x,16)),seed=h.match(/.{8}/g).reduce((a,x)=>Math.imul(a^parseInt(x,16),0x01000193)>>>0,0x811c9dc5),r=rand(seed),d=DIRECTIONS[index],out=[];
 const palettes=[['#0b0d0d','#c5c3b5','#393d38','#a36942'],['#06110e','#a2cbb1','#29483a','#c4d6aa'],['#10171f','#b9d2df','#3b5464','#d0af86'],['#1c1215','#d4cabd','#553238','#b94b42']];
 const [bg,ink,mid,accent]=palettes[index];
 const rect=(x,y,w,h,fill,extra='')=>'<rect x="'+n(x)+'" y="'+n(y)+'" width="'+n(w)+'" height="'+n(h)+'" fill="'+fill+'" '+extra+'/>';
 const line=(x1,y1,x2,y2,stroke,width=1,opacity=1)=>'<path d="M'+n(x1)+' '+n(y1)+'L'+n(x2)+' '+n(y2)+'" fill="none" stroke="'+stroke+'" stroke-width="'+width+'" opacity="'+opacity+'"/>';
 const path=(p,stroke,width=1,opacity=1,fill='none')=>'<path d="'+p+'" fill="'+fill+'" stroke="'+stroke+'" stroke-width="'+width+'" opacity="'+opacity+'"/>';
 const label=(x,y,t,size=12,color=ink,extra='')=>'<text x="'+x+'" y="'+y+'" fill="'+color+'" font-family="monospace" font-size="'+size+'" '+extra+'>'+xml(t)+'</text>';
 out.push(rect(0,0,1000,1090,bg),rect(40,40,920,920,'none','stroke="'+mid+'" stroke-width="1"'));
 for(let i=0;i<4;i++){const c=[[70,70],[930,70],[930,930],[70,930]][i];out.push(line(c[0]-14,c[1],c[0]+14,c[1],ink,1,.55),line(c[0],c[1]-14,c[0],c[1]+14,ink,1,.55))}
 out.push('<g transform="rotate('+g.axis+' 500 500)">');
 const fault=g.fault;
 if(index===0){
  // Monumental slabs, with actual fingerprint-derived bands and etched microstructure.
  for(let i=0;i<13;i++){
   let y=106+i*61,hgt=51,f=fault(y+25),gap=20+bytes[i%32]%26;
   for(const s of [-1,1]){
    let outer=s<0?112+bytes[(i+8)%32]%85:888-bytes[(i+21)%32]%85,inner=f+s*gap;
    let left=Math.min(outer,inner),right=Math.max(outer,inner),w=right-left;if(w<18)continue;
    let notch=8+bytes[(i+14)%32]%27,shape='M'+n(left+notch)+' '+y+'H'+n(right)+'L'+n(right-notch/2)+' '+(y+hgt)+'H'+n(left)+'Z';
    out.push(path(shape,mid,1,.96,i%5===0?'#70736a':'#222825'));
    for(let j=0;j<6;j++){let yy=y+7+j*7,xx=left+11+r()*w*.23,len=(.15+r()*.65)*(right-xx-10);out.push(line(xx,yy,xx+len,yy,j===0?ink:mid,1,j===0?.72:.9))}
    out.push(line(left+5,y+hgt,right-9,y+hgt,ink,1,.33));
   }
  }
  out.push(path(g.path,accent,4,.93));
  for(let i=0;i<8;i++){let y=124+i*99,f=fault(y);out.push(line(f-10,y,f+10,y,accent,1,.7))}
 }else if(index===1){
  // Each byte contributes exactly eight bits; the remaining field repeats the same register.
  for(let y=0;y<32;y++)for(let x=0;x<32;x++){
   let xx=120+x*24.5,yy=122+y*24.5,bit=(bytes[(y*4+Math.floor(x/8))%32]>>(7-x%8))&1;
   const distance=Math.abs(xx-fault(yy)),cut=distance<14+bytes[y%32]%31;if(cut)continue;
   if(bit){out.push(rect(xx-4,yy-5,9,10,ink,'opacity="'+(.53+r()*.37).toFixed(2)+'"'));if((x+y)%5===0)out.push(line(xx+6,yy,xx+13,yy,accent,1,.7))}
   else out.push(rect(xx-3,yy-3,6,6,'none','stroke="'+mid+'" stroke-width="1"'));
  }
  for(let i=0;i<5;i++){let yy=170+i*165;out.push(line(97,yy,902,yy,mid,1,.65))}
  out.push(path(g.path,accent,2.5,1));
  for(let y=0;y<8;y++){let yy=155+y*96;out.push(label(78,yy,h.slice(y*8,y*8+4),10,mid))}
 }else if(index===2){
  for(let i=0;i<=16;i++){let xy=100+i*50;out.push(line(100,xy,900,xy,mid,1,.36),line(xy,100,xy,900,mid,1,.36))}
  for(let i=0;i<32;i++){
   let y=118+i*24.5,f=fault(y),offset=15+bytes[i]%30;
   for(let s of [-1,1]){
    const outer=s<0?110+bytes[(i+4)%32]%100:890-bytes[(i+19)%32]%100,inner=f+s*offset;
    let xx=Math.min(outer,inner),w=Math.abs(outer-inner);
    if(w<10)continue;
    out.push(rect(xx,y-6,w,12,'none','stroke="'+ink+'" stroke-width=".9" opacity=".65"'));
    let w2=w*(.2+bytes[(i+11)%32]/380);out.push(rect(s<0?inner-w2:inner,y-3,w2,6,mid));
    out.push(line(outer,y-9,outer,y+9,ink,1,.7));
   }
   if(i%4===0){out.push(label(905,y+4,bytes[i].toString(16).padStart(2,'0'),10,accent))}
  }
  out.push(path(g.path,accent,2.6,.95));
  for(let i=0;i<8;i++){let y=150+i*100,f=fault(y);out.push(line(f-16,y,f+16,y,accent,1,.8),rect(f-3,y-3,6,6,bg,'stroke="'+accent+'"'))}
 }else{
  for(let i=0;i<22;i++){
   let y=109+i*36,f=fault(y+10),gap=13+bytes[i%32]%60;
   for(let s of [-1,1]){
    let inner=f+s*gap,outer=s<0?112+bytes[(i+7)%32]%120:888-bytes[(i+13)%32]%120;
    let left=Math.min(outer,inner),w=Math.abs(inner-outer);if(w<10)continue;let height=10+bytes[(i+19)%32]%20;
    out.push(rect(left+s*10,y+9,w,height,accent,'opacity=".18"'),rect(left-s*6,y-4,w,height,mid,'opacity=".48"'));
    out.push(rect(left,y,w,height,i%5===0?ink:i%3===0?accent:mid,'opacity="'+(i%3===0?.9:.75)+'"'));
    if(i%2===0)out.push(line(left+4,y+3,left+w-4,y+3,ink,1,.57));
    for(let j=0;j<3;j++){let xx=left+r()*w;out.push(rect(xx,y-2,1+r()*2,height+5,bg,'opacity=".6"'))}
   }
  }
  out.push(path(g.path,accent,3,.95));
  for(let i=0;i<30;i++){let y=120+r()*760,f=fault(y);out.push(line(f-30-r()*34,y,f+30+r()*34,y,accent,.8,.22))}
 }
 out.push('</g>');
 // Every plate retains full reference as actual visible characters, not decorative fake data.
 out.push(line(40,978,960,978,mid,1,1),label(48,1005,'POSTMORTEM / '+d.name.toUpperCase(),17),label(48,1032,'ARCHIVE REF  0x'+h.slice(0,32),15),label(48,1055,'               '+h.slice(32),15),label(952,1055,'STUDY · UNREVIEWED',12,accent,'text-anchor="end"'));
 return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1090" role="img"><title>'+xml(record.label+' / '+d.name)+'</title><desc>'+xml('Proposed artistic study of archive record. Full original reference 0x'+h+'. Historical relationship pending independent review.')+'</desc><metadata>'+xml(JSON.stringify({schema:'postmortem-direction-study-v1',reference:'0x'+h,record_id:record.id,original_svg_sha256:record.original_sha256,direction:d.key,status:'unreviewed visual study'}))+'</metadata>'+out.join('')+'</svg>';
}
