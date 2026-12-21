const fs=require('fs'),path=require('path'),crypto=require('crypto'),vm=require('vm'),assert=require('assert/strict');
const dir=__dirname, root=path.dirname(dir), out=process.argv[2]||path.join(dir,'generated'), staged=process.argv[3];
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const decode=s=>s.replace(/&(?:amp|quot|apos|lt|gt|#39|#x27);/g,m=>({'&amp;':'&','&quot;':'"','&apos;':"'",'&lt;':'<','&gt;':'>','&#39;':"'",'&#x27;':"'"}[m]));
let rows;
if(staged){rows=fs.readdirSync(staged).filter(f=>f.endsWith('.json')).sort().flatMap(f=>JSON.parse(fs.readFileSync(path.join(staged,f),'utf8')));}
else{
 const records=JSON.parse(fs.readFileSync(path.join(root,'incidents/verified-v1.json'),'utf8')).selected;
 const sheet=fs.readFileSync(path.join(root,'art/contact-sheet-v1.html'),'utf8');
 const figs=[...sheet.matchAll(/<figure><img[^>]+alt="([^"]*)" src="data:image\/svg\+xml;base64,([^"]+)"[^>]*><figcaption><b>(\d+)\. ([^<]+)<\/b>/g)];
 assert.equal(figs.length,records.length);
 rows=records.map((r,i)=>({row:i+1,label:r.label,date:r.date,network:r.chain,fingerprint:r.txHash.toLowerCase().replace(/^0x/,''),original_base64:figs[i][2],original_label:figs[i][4],original_row:Number(figs[i][3])}));
}
assert.equal(rows.length,256);
const pilot=JSON.parse(fs.readFileSync(path.join(dir,'HISTORICAL_PILOT.json'),'utf8')).records;
const lab=fs.readFileSync(path.join(dir,'index.html'),'utf8');
const core=lab.slice(lab.indexOf('const READINGS='),lab.indexOf('const STYLES='))+lab.slice(lab.indexOf('function rand('),lab.indexOf('function strataParts('))+lab.slice(lab.indexOf('function archivedGeometry('),lab.indexOf('function imageParts('));
const plate=fs.readFileSync(path.join(dir,'archive-plate.js'),'utf8');
const ctx=vm.createContext({});vm.runInContext(core+plate+';this.plate=plate;this.monolithParts=monolithParts;this.READINGS=READINGS;',ctx);
const hashes=new Set(), bodies=new Set(), ids=new Set();
const manifest=rows.map((r,i)=>{
 assert.equal(r.row,i+1);assert.equal(r.original_row,i+1);assert.equal(decode(r.original_label),r.label);assert.match(r.fingerprint,/^[0-9a-f]{64}$/);assert(!ids.has(r.fingerprint));ids.add(r.fingerprint);
 const original=Buffer.from(r.original_base64,'base64');const short=r.fingerprint.slice(0,8)+'...'+r.fingerprint.slice(-8);assert(original.toString().includes(short),'Original reference mismatch row '+r.row);assert(original.toString().includes(r.date.slice(0,4)+'</text>'),'Original year mismatch row '+r.row);
 const known=pilot.find(p=>p.fingerprint===r.fingerprint), original_sha256=sha(original);
 if(known)assert.equal(original_sha256,known.original_svg_sha256);
 const entry={row:r.row,id:known?.id||'H-'+r.fingerprint.slice(0,16),label:r.label,date:r.date,network:r.network,fingerprint:r.fingerprint,original_sha256,original_base64:r.original_base64,history:known?{summary:known.summary,significance:known.significance,interpretation:known.interpretation,sources:known.sources}:null,status:known?'Event summary source-checked; exact transaction relationship pending independent review.':'Original archive listing; event narrative and transaction relationship pending independent review.'};
 entry.plates=ctx.READINGS.map(([reading],j)=>{
 const body=ctx.monolithParts(0,j,r.fingerprint);const bodyHash=sha(body);assert(!bodies.has(bodyHash),'Identical art body '+entry.id+' '+reading);bodies.add(bodyHash);
 const svg=ctx.plate(entry,j);assert(svg.includes(r.fingerprint)&&svg.includes(r.fingerprint.slice(0,32))&&svg.includes(r.fingerprint.slice(32)));assert.equal(svg,ctx.plate(entry,j));const digest=sha(svg);assert(!hashes.has(digest));hashes.add(digest);return {reading,work_id:entry.id+'-monolith-'+String(j+1).padStart(2,'0')+'-v1',svg_sha256:digest,art_body_sha256:bodyHash};
 });return entry;
});
assert.equal(new Set(manifest.map(x=>x.id)).size,256);assert.equal(hashes.size,2048);assert.equal(bodies.size,2048);
const data={schema:'postmortem-archive-edition-v1',status:'Proposed historical edition, pending independent review',original_contact_sheet_blob:'4f538fc8734bfd7c9adbf1acb4a67f7968ae7639',record_count:256,plate_count:2048,records:manifest};
fs.mkdirSync(out,{recursive:true});
fs.writeFileSync(path.join(out,'archive-data.json'),JSON.stringify(data));
fs.writeFileSync(path.join(out,'archive-renderer.js'),core+plate);
for(const f of ['index.html','archive.html','directions.html','directions.js','culture.html','culture.js'])fs.copyFileSync(path.join(dir,f),path.join(out,f));
fs.writeFileSync(path.join(out,'archive-review.json'),JSON.stringify({...data,records:manifest.map(({original_base64,...r})=>({...r,review:{historical_sources:'pending',transaction_role:'pending',artist_approval:'pending',rights_review:'pending'}}))},null,2)+'\n');
console.log('PASS: 256 original label, year and abbreviated reference matches; 256 unique full references; 2,048 distinct deterministic art bodies and plate digests; '+manifest.filter(r=>r.history).length+' source-checked event summaries.');
