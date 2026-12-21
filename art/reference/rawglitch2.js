// POSTMORTEM "Raw + glitch II" token art: integer-only reference (proposed, on branch raw-glitch-ii).
//
// Specification for src/Renderer.sol: whole numbers, 32-bit wrapping PRNG, truncating division
// (signed), so the contract must return byte-for-byte the same SVG for every incident and edition.
//
//   render({txHash, year, chainId, vulnClass 0..7, lossTier 1..5, label}, edition 0..7) -> SVG
//
// What the record controls:
//   lossTier  size of the block (tier 1 is a small object in a field, tier 5 overruns the plate) and the tally
//   vulnClass the form of the break: 0 the block contains itself, 1 the halves disagree, 2 a doorway,
//             3 a span over a void, 4 interlocking teeth, 5 a bore, 6 a mass on a point, 7 rubble
//   year      the palette era and the struck-out date
//   txHash    everything else: composition, fracture, surfaces, slices, and the 64 bars at the foot
//   edition   one of eight readings of the same block
(function (root) {
"use strict";
var READINGS=["INTEGRITY","ANOMALY","FRACTURE","ABSENCE","RESIDUE","ECHO","RECONSTRUCTION","MEMORY"];
// ground, ink, mid, accent, etch, line
var PAL=[
["#ddd2ba","#23211d","#887f73","#a8301f","#ddd2ba","#23211d"],
["#07120f","#b5dcc0","#2c5a45","#d3e08a","#b5dcc0","#b5dcc0"],
["#0f1822","#bcd6e4","#33586f","#d9a860","#bcd6e4","#bcd6e4"],
["#1d1013","#e2d6c4","#a32a26","#c98a3c","#1d1013","#e2d6c4"],
["#e9dfc6","#141414","#1f52c4","#e2301f","#f5c518","#141414"],
["#121212","#efe6d2","#d92b1e","#f5c518","#121212","#efe6d2"],
["#f0b712","#141414","#c9361f","#157f7a","#fbf2dc","#141414"],
["#3d86c6","#141414","#efe6d2","#e2301f","#141414","#141414"],
["#dd2f20","#141414","#f3ead6","#f5c518","#141414","#141414"],
["#f3a6b8","#16130f","#e2301f","#1f43c4","#f3a6b8","#16130f"],
["#0d4a3e","#f1e8d4","#f08aa4","#e8f23a","#0d4a3e","#f1e8d4"],
["#2a2fc9","#f3ead6","#101018","#ff5a26","#f3ead6","#f3ead6"]];
var DIG=["M2 1 12 0 14 20 0 21z","M3 4 8 0V21","M0 4 7 0 13 5 0 21H14","M0 1H12L5 9 13 14 8 21 0 19","M9 21V0L0 14H14","M13 0H2L1 9 11 8 13 16 7 21 0 19","M11 0 1 12 3 21 12 20 13 12 2 11","M0 1H13L4 21","M4 9 1 3 7 0 12 4 1 16 6 21 13 17z","M12 10 2 9 1 2 10 0 13 4 9 21"];
var HW=[0,190,270,365,455,600], DEP=[0,16,24,34,46,62];
function tdiv(a,b){return (a/b)|0}
function render(inc,ed){
 var hex=inc.txHash.toLowerCase().replace(/^0x/,""),cls=inc.vulnClass,tier=inc.lossTier,k,i;
 function B(n){return parseInt(hex.substr(n*2,2),16)}
 var s=0x811c9dc5;for(k=0;k<8;k++)s=Math.imul(s^parseInt(hex.substr(k*8,8),16),0x01000193)>>>0;
 function next(){s=(s+0x6D2B79F5)>>>0;var t=Math.imul(s^(s>>>15),1|s)>>>0;t=((t+Math.imul(t^(t>>>7),61|t))>>>0^t)>>>0;return (t^(t>>>14))>>>0}
 function R(n){return Math.floor(next()*n/4294967296)}
 var era=inc.year<2016?0:inc.year<2020?1:inc.year<2022?2:inc.year<2024?3:4;
 var p=PAL[era*2+R(4)];
 if(ed===7)p=[p[1],p[0],p[2],p[3],p[4],p[0]];
 // block
 var W=HW[tier],asp=78+R(45),H=tdiv(W*asp,100);if(tier===5)H=W;
 var room=tier<3?1:0,sgx=R(2)?1:-1,sgy=R(2)?1:-1;
 var cx=500+sgx*(tier===1?90+R(110):tier===2?40+R(80):R(40)),cy=470+sgy*(tier===1?60+R(110):tier===2?30+R(60):R(30));
 var D=DEP[tier],axis=(B(0)&3)*90,stepped=(B(0)&4)!==0;
 var fa=-W+tdiv(2*W*(28+B(1)%45),100),fb=-W+tdiv(2*W*(28+B(2)%45),100);
 var y0=cy-H;
 function fault(y,row){var u=tdiv((y-y0)*1000,2*H);if(u<0)u=0;if(u>1000)u=1000;
  if(stepped)u=tdiv(u,251)*333;
  var f=cx+fa+tdiv((fb-fa)*u,1000);
  if(cls===4&&row>=0)f+=(row%2?1:-1)*tdiv(W*20,100);
  return f}
 var prof=R(4),ph=R(4);
 function outer(y,side){var u=tdiv((y-y0)*1000,2*H),w=W,v=u<500?500-u:u-500;
  if(cls===6)w=tdiv(W*(14+tdiv((1000-u)*96,1000)),100);
  else if(prof===0)w-=tdiv(W*v*44,100000);
  else if(prof===1)w-=tdiv(W*(500-v)*40,100000);
  else if(prof===2)w-=tdiv(W*(side<0?u:1000-u)*26,100000);
  return cx+side*w}
 var pick=R(5),out="",sil="";
 function rows(n){var a=[],t=0,j;for(j=0;j<n;j++){a[j]=420+R(1500);t+=a[j]}var y=y0;return a.map(function(q){var h=tdiv(2*H*q,t),r=[y,y+h];y+=h;return r})}
 var n0=(tier===1?4:5)+R(4),rl=rows(n0),rr=cls===1?rows(3+R(8)):rl;
 pick%=n0;
 var span=1+R(n0-1);
 function poly(a){return "M"+a[0]+" "+a[1]+" "+a[2]+" "+a[3]+" "+a[4]+" "+a[5]+" "+a[6]+" "+a[7]+"z"}
 for(var side=-1;side<=1;side+=2){
  var rs=side<0?rl:rr,list=[];
  for(i=0;i<rs.length;i++){
   var t=rs[i][0],b=rs[i][1];
   var o1=outer(t,side)+side*(R(61)-30)*W/365|0,o2=outer(b,side)+side*(R(61)-30)*W/365|0,tone=R(100),tex=R(9),keep=R(100),s1=1+R(99),s2=1+R(99),sl=R(41)-20;
   if(ed===3&&side===(B(3)&1?1:-1))continue;
   var gap=ed===2?tdiv(W*9,100)+6:ed===6?tdiv(W*5,100)+5:3;
   if(cls===3&&!(i===span)&&ed!==1)gap+=tdiv(W*26,100);
   if(cls===3&&i===span&&ed===2)gap=2;
   var i1=fault(t,i)+side*gap,i2=fault(b-1,i)+side*gap;
   if(cls===1&&side>0){t+=tdiv(H*16,100);b+=tdiv(H*16,100)}
   if(side*(o1-i1)<12)o1=i1+side*12;if(side*(o2-i2)<12)o2=i2+side*12;
   var dx=0,dy=0,hot=false;
   if(ed===1&&i===pick&&side===(B(4)&1?1:-1)){dx=(tier===5?-1:1)*side*tdiv(W*(30+s1%20),100);hot=true}
   if(ed===2){dx=side*tdiv(W*7,100);dy=side*tdiv(H*12,100)}
   if(ed===4){ // a remnant beside the fracture
     if(keep<22)continue;var fr=8+keep%30;o1=i1+tdiv((o1-i1)*fr,100);o2=i2+tdiv((o2-i2)*(fr+6),100);if(side*(o1-i1)<8)o1=i1+side*8;if(side*(o2-i2)<8)o2=i2+side*8;
     dy=tdiv((keep-50)*H,400)}
   var q1=0,q2=0;if(cls===7){q1=tdiv(sl*W,260);q2=-q1;dx+=tdiv((s2-50)*W,500)}
   list.push({c:[o1+dx,t+dy+q1,i1+dx,t+dy+q2,i2+dx,b+dy+q2,o2+dx,b+dy+q1],tone:hot?0:tone<16?16:tone,tex:tex,s1:s1,s2:s2,h:b-t});
  }
  if(side>0)list.reverse();if(ed===1){var hi=list.findIndex(function(l){return l.tone===0});if(hi>=0)list.push(list.splice(hi,1)[0])}
  for(i=0;i<list.length;i++){
   var L=list[i],c=L.c,o=-side*D,x1=c[0],y1=c[1],x2=c[2],y2=c[3],x3=c[4],y3=c[5],x4=c[6],y4=c[7];
   sil+=poly(c);
   if(side<0)out+='<path class="s" d="'+poly([x1,y1,x2,y2,x2+o,y2-o,x1+o,y1-o])+'"/><path class="d" d="'+poly([x2,y2,x3,y3,x3+o,y3-o,x2+o,y2-o])+'"/>';
   else out+='<path class="s" d="'+poly([x4,y4,x3,y3,x3+o,y3-o,x4+o,y4-o])+'"/><path class="d" d="'+poly([x2,y2,x3,y3,x3+o,y3-o,x2+o,y2-o])+'"/>';
   out+='<path class="'+(L.tone<16?"c":L.tone<56?"k":"m")+'" d="'+poly(c)+'"/>';
   // surface: ledger lines, redaction, ticks, etching, or nothing
   var lo=Math.min(x1,x2,x3,x4),lf=Math.max(Math.min(x1,x2),Math.min(x3,x4))+9,rt=Math.min(Math.max(x1,x2),Math.max(x3,x4))-9,yt=Math.max(y1,y2),yb=Math.min(y3,y4),h=yb-yt,w=rt-lf;
   if(w>24&&h>16){
    var e=L.tone>=16&&L.tone<56?"i":"j",d="";
    if(L.tex===0||L.tex===8){ // ruled
      var st=7+L.s1%7;for(k=yt+st;k<yb-4;k+=st)d+="M"+(lf+(L.s2*k)%tdiv(w,5))+" "+k+"H"+(rt-(L.s1*k)%tdiv(w,3));
      out+='<path class="'+e+' u" d="'+d+'"/>';
    }else if(L.tex===1||L.tex===7){ // redaction
      var bh=h>90?18:h>40?11:6,rw=0;for(k=yt+bh;k<yb-tdiv(bh,2)&&rw<6;k+=bh*2,rw++)d+="M"+lf+" "+k+"H"+(rw%3===2?lf+tdiv(w*L.s1,100):rt);
      out+='<path class="'+e+'" stroke-width="'+bh+'" stroke-dasharray="'+(20+L.s1)+" 7 "+(8+L.s2)+" 9 "+(30+L.s1%37)+' 6" d="'+d+'"/>';
    }else if(L.tex===2){ // ticks
      out+='<path class="'+e+'" stroke-width="'+tdiv(h*(35+L.s1%40),100)+'" stroke-dasharray="'+(1+L.s1%4)+" "+(4+L.s2%7)+" "+(2+L.s2%9)+" "+(3+L.s1%5)+'" d="M'+lf+" "+tdiv(yt+yb,2)+"H"+rt+'"/>';
    }else if(L.tex===3){ // etched
      for(k=0;k<9;k++){var g=lf+tdiv(w*((L.s1*(k+3)*7)%90),100);d+="M"+g+" "+(yt+6+tdiv((h-12)*((L.s2*(k+1)*13)%100),100))+"H"+(g+tdiv((rt-g)*((L.s1+k*29)%100),100))}
      out+='<path class="'+e+' u" d="'+d+'"/>';
    }else if(L.tex===5){ // halftone, growing toward one edge
      var sp=11+L.s1%6,nr=Math.min(9,tdiv(h-6,sp));for(k=0;k<nr;k++){g=L.s2&1?k:nr-1-k;out+='<path class="'+e+' r" stroke-width="'+(2+tdiv((sp-2)*(g+1),nr))+'" stroke-dasharray=".1 '+sp+'" d="M'+(lf+6+(k&1?tdiv(sp,2):0))+" "+(yt+tdiv(sp,2)+4+k*sp)+"H"+(rt-4)+'"/>'}
    }else if(L.tex===6){ // character cells: each row is drawn from two bytes of the hash
      var ce=h>90?16:h>44?11:7,nr2=Math.min(7,tdiv(h-4,ce+3));for(k=0;k<nr2;k++){var q8=B((L.s1+k*2)%32),q9=B((L.s1+k*2+1)%32);out+='<path class="'+e+'" stroke-width="'+ce+'" stroke-dasharray="'+[1+(q8>>6),1+(q8>>4&1),1+(q8>>2&3),1+(q8&1),1+(q9>>5&3),1+(q9>>3&1)].map(function(v){return v*ce}).join(" ")+'" d="M'+lf+" "+(yt+4+tdiv(ce,2)+k*(ce+3))+"H"+rt+'"/>'}
    }}
  }
 }
 // the wound: one form per class
 var fm=fault(cy,-1),r,wound="";
 if(cls===5){r=tdiv(W*(22+B(5)%12),100);var cc=function(x,y,r){return "M"+(x-r)+" "+y+"a"+r+" "+r+" 0 1 0 "+(2*r)+" 0a"+r+" "+r+" 0 1 0 "+(-2*r)+" 0"};
  wound='<path class="s" d="'+cc(fm,cy,r)+'"/><clipPath id="v"><path d="'+cc(fm,cy,r)+'"/></clipPath><path class="g" clip-path="url(#v)" d="'+cc(fm+tdiv(D*3,4),cy-tdiv(D*3,4),r)+'"/><path class="o" d="'+cc(fm,cy,r)+'"/>';}
 if(cls===2){r=tdiv(W*(17+B(5)%10),100);var dh=tdiv(H*(50+B(6)%30),100),bt=cy+H-tdiv(H*2,10);
  wound='<path class="s" d="M'+(fm-r)+" "+bt+"v-"+2*dh+"h"+2*r+"v"+2*dh+'z"/><path class="g" d="M'+(fm-r+D)+" "+bt+"v-"+(2*dh-D)+"h"+(2*r-D)+"v"+(2*dh-D)+'z"/><path class="o" d="M'+(fm-r)+" "+bt+"v-"+2*dh+"h"+2*r+"v"+2*dh+"zM"+(fm-r)+" "+(bt-2*dh)+"l"+D+" "+D+'"/>';}
 var fp="",yy=[y0-24,y0+tdiv(H,2),cy,y0+tdiv(H*3,2),cy+H+24];
 if(stepped)fp="M"+fault(yy[0],-1)+" "+yy[0]+"V"+yy[1]+"H"+fault(cy-1,-1)+"V"+cy+"H"+fault(yy[3]-1,-1)+"V"+yy[3]+"H"+fault(yy[4],-1)+"V"+yy[4];
 else fp="M"+fault(yy[0],-1)+" "+yy[0]+"L"+fault(yy[4],-1)+" "+yy[4];
 var body="";
 if(ed===5)body+='<path id="e" class="z" d="'+sil+'"/>'+[1,2,3].map(function(n){return '<use href="#e" x="'+(sgx*-n*(18+tier*8))+'" y="'+(sgy*-n*(14+tier*6))+'"/>'}).join("");
 body+='<g id="b">'+out+'<path class="f" d="'+fp+'"/>'+wound+"</g>";
 if(cls===0){ // the block contains itself
  var q=ed===2?3:2,m=38+B(5)%10;
  body+=[1,2].map(function(n){var z=n===1?m:tdiv(m*m,100),X=tdiv(fm*(100-z),1)/100|0,Y=tdiv(cy*(100-z),100);
   var g=tdiv(W*z*118,10000),gh=tdiv(H*z*118,10000);
   return '<path class="g o" d="M'+(X+tdiv(cx*z,100)-g)+" "+(cy-gh)+"h"+2*g+"v"+2*gh+"h"+(-2*g)+'z"/><use href="#b" transform="translate('+X+" "+Y+") scale(."+(z<10?"0":"")+z+')"/>'}).join("");
 }
 if(ed===6){var st2="";for(i=0;i<5;i++){var sy=y0+tdiv(H*(2*i+1),5),l=tdiv(W*22,100);st2+="M"+(fault(sy,-1)-l)+" "+(sy-10)+"v20m0-10h"+2*l+"m0-10v20"}body+='<path class="b" d="'+st2+'"/>'}
 if(ed===4){var du="";for(i=0;i<26;i++){var z=3+R(tier*4+4);du+="M"+(cx-W+R(2*W))+" "+(cy-H+R(2*H))+"h"+z+"v"+z+"h-"+z+"z"}body+='<path class="k" d="'+du+'"/>'}
 // hand marks
 var ys=tier<3?80-tier*12:44-tier*4,yw=tdiv(ys*62,10),hx,hy;ys=[0,9,7,5,4,4][tier];yw=ys*70;
 // in canvas space, away from the block after rotation
 var ox=cx-500,oy=cy-470,rx=axis===0?ox:axis===90?-oy:axis===180?-ox:oy,ry=axis===0?oy:axis===90?ox:axis===180?-oy:-ox;
 hx=rx>0?46+B(8)%30:950-yw-B(8)%30;hy=ry>0?50+B(9)%24:880-ys*21-B(9)%24;
 var tx=rx>0?880-tier*18-B(10)%40:60+B(10)%40,ty=ry>0?60+B(11)%30:820-B(11)%30;
 var yr=String(inc.year),hand='<g class="y" transform="translate('+hx+" "+hy+") scale("+ys+')">';
 var ypath="";hand+='<path class="Y" d="';
 for(i=0;i<4;i++)ypath+='<path transform="translate('+i*18+')" d="'+DIG[+yr[i]]+'"/>';
 hand='<g class="y" transform="translate('+hx+" "+hy+") scale("+ys+')">'+(tier>2?'<path class="g" d="M-7-5 76-6 75 27-6 26z"/>':"")+ypath+'<path class="x" d="M-3 '+(9+B(12)%5)+"L"+71+" "+(6+B(13)%8)+'"/></g>';
 var ta="";for(i=0;i<Math.min(tier,4);i++)ta+="M"+(tx+i*(tier<3?28:17))+" "+(ty+B(14+i)%7)+"v"+((tier<3?72:48)+B(18+i)%12);
 if(tier===5)ta+="M"+(tx-12)+" "+(ty+46)+"l78-34";
 if(tier>2)hand+='<path class="g" d="M'+(tx-22)+" "+(ty-16)+"h"+(Math.min(tier,4)*17+30)+"v92h-"+(Math.min(tier,4)*17+30)+'z"/>';hand+='<path class="h" d="'+ta+'"/>';
 // slices
 var nb=[1,3,6,2,4,4,2,3][ed],bands="";
 for(i=0;i<nb;i++){var by=40+(B(20+i)*3+i*97)%840,bhh=6+B(23+i)%(ed===2?64:34),bx=(B(26+i)&1?1:-1)*(16+B(26+i)%(20+tier*14));
  bands+='<clipPath id="c'+i+'"><path d="M0 '+by+"h1000v"+bhh+'H0z"/></clipPath><g opacity=".999" clip-path="url(#c'+i+')"><path class="g" d="M-60 0h1120v1000H-60z"/><use href="#a" x="'+bx+'"/></g>'}
 var mem="";
 if(ed===7){var my=0,md="";for(i=0;i<22&&my<940;i++){var on=36-i+B(i)%16,off=5+i*1+B(31-i)%9;md+="M-60 "+my+"h1120v"+on+"H-60z";my+=on+off}mem='<clipPath id="m"><path d="'+md+'"/></clipPath>'}
 var wire=ed===6;
 var ch=[3,6,13,6,5,9,3,7][ed];
 var css="path{fill:none}.g{fill:"+p[0]+"}"
 +".k,.m,.c,.s,.d,.o{stroke:"+p[5]+";stroke-width:"+(tier<3?4:5)+";stroke-linejoin:round}"
 +(wire?".k,.m,.c,.s,.d{fill:"+p[0]+"}.c{fill:"+p[3]+"}":".k{fill:"+p[1]+"}.m{fill:"+p[2]+"}.c,.s{fill:"+p[3]+"}.d{fill:"+(p[5]===p[1]?p[1]:p[5])+"}")
 +".i{stroke:"+(wire?p[5]:p[0])+"}.j{stroke:"+(wire?p[5]:p[4])+"}.u{stroke-width:1.6}.r{stroke-linecap:round}.f,.b{stroke:"+p[3]+";stroke-width:"+(ed===2?9:5)+"}.b{stroke-width:9}.z{stroke:"+p[3]+";stroke-width:3}"
 +".y{stroke:"+p[5]+";stroke-width:"+(ys>6?2.6:3)+";stroke-linecap:round;stroke-linejoin:round}.x{stroke:"+p[3]+"}.h{stroke:"+p[5]+";stroke-width:"+(tier<3?13:8)+";stroke-linecap:round}text{font:15px monospace;fill:#efe6d2}.w{stroke:#efe6d2}";
 var bars="";for(i=0;i<64;i++)bars+="M"+(40+i*4)+" 986v-"+(4+parseInt(hex[i],16)*2);
 var bx8="";for(i=0;i<8;i++)bx8+="M"+(844+i*15)+" 958h10v10h-10z"+(i===ed?"l10 10m0-10l-10 10":"");
 return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1000" width="1000" height="1000"><style>'+css+"</style>"
 +'<filter id="x" color-interpolation-filters="sRGB" x="0" y="0" width="1" height="1"><feColorMatrix values="1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0"/><feOffset dx="-'+ch+'" result="r"/><feColorMatrix in="SourceGraphic" values="0 0 0 0 0 0 1 0 0 0 0 0 1 0 0 0 0 0 1 0"/><feOffset dx="'+ch+'"/><feBlend in2="r" mode="screen"/></filter>'
 +'<filter id="w" color-interpolation-filters="sRGB" filterUnits="userSpaceOnUse" x="-120" y="-60" width="1240" height="1120"><feTurbulence baseFrequency=".03" numOctaves="2" seed="'+(B(0)+1)+'"/><feDisplacementMap in="SourceGraphic" scale="'+(ed===0?6:9)+'">'+(ed?'<animate attributeName="scale" values="9;9;9;9;'+(ed===2?44:28)+';9;9;14;9" dur="7s" repeatCount="indefinite" calcMode="discrete"/>':"")+"</feDisplacementMap></filter>"
 +mem+'<path class="g" d="M0 0h1000v1000H0z"/><g filter="url(#x)"><path class="g" d="M-60-20h1120v1040H-60z"/><g id="a" filter="url(#w)"><g'+(ed===7?' clip-path="url(#m)"':"")+'><g transform="rotate('+axis+' 500 470)">'+body+"</g></g>"+hand+"</g>"+bands+"</g>"
 +'<path d="M0 940h1000v60H0z" style="fill:#121212"/><path class="w" stroke-width="2" d="'+bars+'"/><path class="w" stroke-width="1.5" d="'+bx8+'"/><text x="320" y="967">'+inc.label+'</text><text x="320" y="986" style="font-size:12px;opacity:.6">'+(inc.chainId?"0x":"")+hex+'</text><text x="960" y="988" text-anchor="end">'+READINGS[ed]+'</text></svg>';
}
var api={render:render,READINGS:READINGS};if(typeof module!=="undefined"&&module.exports)module.exports=api;else root.RawGlitch=api;
})(typeof self!=="undefined"?self:this);
