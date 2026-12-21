// Cultural studies: original visual compositions; no actual chat logs, user handles, or messages.
const CULTURE=[
 {name:'Channel Memory',key:'channel',desc:'A communal terminal remembered through anonymous glyphs and disappearing lines. Inspired by IRC, not an actual transcript.'},
 {name:'Underground Press',key:'press',desc:'A photocopied archival sheet, editorial rules and ink registration, inspired by independent hacker zines rather than their specific imagery.'},
 {name:'ANSI Relic',key:'ansi',desc:'A character-cell artwork using the record’s bytes as a constrained visual vocabulary, inspired by the digital underground’s text-mode art.'}
];
function cultureArt(rec,i){
 const h=rec.fingerprint,b=h.match(/../g).map(x=>parseInt(x,16)),g=archivedGeometry(h),randSeed=h.match(/.{8}/g).reduce((a,x)=>Math.imul(a^parseInt(x,16),0x01000193)>>>0,0x811c9dc5),r=rand(randSeed),d=CULTURE[i],out=[];
 const [bg,ink,secondary,accent]=[['#0b1210','#c0d5b2','#354e40','#b6a47a'],['#d3c9b5','#282d2a','#887f73','#913d31'],['#111623','#d4d3ba','#526579','#bda36e']][i];
 const rect=(x,y,w,hh,fill,extra='')=>'<rect x="'+n(x)+'" y="'+n(y)+'" width="'+n(w)+'" height="'+n(hh)+'" fill="'+fill+'" '+extra+'/>';
 const line=(x,y,x2,y2,stroke,w=1,op=1)=>'<path d="M'+n(x)+' '+n(y)+'L'+n(x2)+' '+n(y2)+'" fill="none" stroke="'+stroke+'" stroke-width="'+w+'" opacity="'+op+'"/>';
 const txt=(x,y,s,size=12,fill=ink,extra='')=>'<text x="'+n(x)+'" y="'+n(y)+'" font-family="monospace" font-size="'+size+'" fill="'+fill+'" '+extra+'>'+xml(s)+'</text>';
 out.push(rect(0,0,1000,1090,bg),rect(38,38,924,924,'none','stroke="'+secondary+'" stroke-width="1"'));
 if(i===0){
   out.push(txt(76,87,'[ CHANNEL MEMORY / ABSTRACT REGISTER ]',18),line(76,104,924,104,secondary));
   for(let j=0;j<34;j++){
    const y=139+j*22,fx=g.fault(Math.min(y,900)),len=40+b[j%32]*1.7,sgn=j%2?1:-1;
    out.push(txt(79,y,String(j+1).padStart(2,'0')+'  '+['[+]','[·]','[-]','[ ]'][b[j%32]%4],12,secondary),txt(180,y,b[j%32].toString(16).padStart(2,'0'),14,accent));
    for(let k=0;k<21;k++){let x=233+k*31.5;if(Math.abs(x-fx)<28+b[j%32]%35)continue;if((k*17+b[(j+k)%32])%7<4)out.push(rect(x,y-11,4+b[(j+k+3)%32]%19,3+(k%3)*2,ink,'opacity="'+(.35+r()*.58).toFixed(2)+'"'));}
    if(j%7===0)out.push(line(238,y+5,Math.min(921,238+len),y+5,secondary,1,.7));
   }
   out.push(line(76,909,924,909,secondary),txt(77,936,'NO TRANSCRIPT / NO CLAIM OF ATTRIBUTION',13,accent));
 }else if(i===1){
   out.push(txt(76,91,'POSTMORTEM / CULTURAL SUPPLEMENT',22,ink),line(76,108,924,108,ink,3),txt(76,134,'INDEPENDENT DIGITAL CULTURE  /  ARTIST STUDY',13));
   for(let y=0;y<42;y++)for(let x=0;x<42;x++){
     const xx=80+x*20,yy=172+y*16.9,fx=g.fault(Math.min(yy,900)),dist=Math.abs(xx-fx),v=b[(x+y*5)%32];if(dist<18+v%26)continue;
     const radius=(.8+(v%8)*.52)*(dist<90?1.2:1);if((x+y+v)%5<4)out.push('<circle cx="'+n(xx)+'" cy="'+n(yy)+'" r="'+n(radius)+'" fill="'+(dist<100?accent:ink)+'" opacity="'+(.25+r()*.65).toFixed(2)+'"/>');
   }
   out.push('<g transform="translate(0 84) scale(1 .81)"><path d="'+g.path+'" fill="none" stroke="'+accent+'" stroke-width="3"/></g>');
   for(let j=0;j<7;j++){let yy=915+j%2*14,xx=80+j*121;out.push(rect(xx,yy,90+b[j]%17,2,secondary))}
   out.push(txt(76,948,'ORIGINAL STUDY / NOT A REPRODUCTION OF A ZINE',12));
 }else{
   const glyphs=['#','+','·','░','▒','▓','■','▐','▌','│','─','╳','╬','▘','▖',' '],colors=['#3a4a61','#627f91','#b7c1b2','#9c694f','#bdac75','#626b85','#b6b9aa','#567369'];
   out.push(txt(78,88,'[ GLYPH REGISTER / 32-BYTE REFERENCE ]',18));
   out.push('<g transform="rotate('+g.axis+' 500 500)">');
   for(let y=0;y<32;y++)for(let x=0;x<32;x++){
    const xx=113+x*24.4,yy=135+y*24.1,bt=b[(x+Math.floor(y/4)*4)%32],value=(bt>>(y%2*4))&15,dist=Math.abs(xx-g.fault(yy));
    if(dist<15+bt%33)continue;
    if(value>=5&&value<=8)out.push(rect(xx-2,yy-19,19,20,colors[(bt+y+x)%colors.length],'opacity="'+(.45+r()*.5).toFixed(2)+'"'));
    else out.push(txt(xx,yy,glyphs[(value+x+y)%16],21,colors[(bt+y+x)%colors.length]));
   }
   out.push('<path d="'+g.path+'" fill="none" stroke="'+accent+'" stroke-width="2.5"/></g>',txt(77,930,'CHARACTER CELLS / NO SAMPLED ARTWORK',13,accent));
 }
 out.push(line(38,978,962,978,secondary),txt(48,1005,'POSTMORTEM / '+d.name.toUpperCase(),17),txt(48,1032,'ARCHIVE REF  0x'+h.slice(0,32),15),txt(48,1055,'               '+h.slice(32),15),txt(952,1055,'CULTURAL STUDY',12,accent,'text-anchor="end"'));
 return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1090" role="img"><title>'+xml(rec.label+' — '+d.name)+'</title><desc>'+xml(d.desc+' Full repository reference 0x'+h+'. Reference relationship pending independent review.')+'</desc><metadata>'+xml(JSON.stringify({schema:'postmortem-cultural-study-v1',reference:'0x'+h,record_id:rec.id,original_svg_sha256:rec.original_sha256,study:d.key,historical_reference_status:'pending',actual_transcript:false}))+'</metadata>'+out.join('')+'</svg>';
}
