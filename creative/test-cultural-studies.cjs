const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),{createHash}=require('node:crypto');
const dir=process.argv[2]||path.join(__dirname,'generated'), read=f=>fs.readFileSync(path.join(dir,f),'utf8'),sha=s=>createHash('sha256').update(s).digest('hex');
const data=JSON.parse(read('archive-data.json')),rows=data.records.filter(r=>[18,19,21].includes(r.row));
assert.equal(rows.length,3);assert.equal(data.records.length,256);assert.equal(data.plate_count,2048);
const ctx=vm.createContext({});
vm.runInContext(read('archive-renderer.js')+read('directions.js')+read('culture.js')+';this.directions=directionArt;this.cultural=cultureArt;this.plateFn=plate;',ctx);
const digests=new Set(),artBodies=new Set();
for(const record of rows){
 assert.equal(sha(Buffer.from(record.original_base64,'base64')),record.original_sha256);
 assert.equal(sha(ctx.plateFn(record,2)),record.plates[2].svg_sha256);
 for(const [fn,count] of [[ctx.directions,4],[ctx.cultural,3]])for(let i=0;i<count;i++){
  const svg=fn(record,i);assert.equal(svg,fn(record,i));assert(svg.startsWith('<svg '));assert(svg.endsWith('</svg>'));
  assert(svg.includes('ARCHIVE REF  0x'+record.fingerprint.slice(0,32)));assert(svg.includes(record.fingerprint.slice(32)));
  const meta=svg.match(/<metadata>(.*)<\/metadata>/)[1].replace(/&quot;/g,'"').replace(/&apos;/g,"'").replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&amp;/g,'&');
  const provenance=JSON.parse(meta);assert.equal(provenance.reference,'0x'+record.fingerprint);assert.equal(provenance.record_id,record.id);assert.equal(provenance.original_svg_sha256,record.original_sha256);
  const digest=sha(svg);assert(!digests.has(digest));digests.add(digest);
  const body=svg.slice(svg.indexOf('</metadata>')+11).split('ARCHIVE REF')[0];const bodyDigest=sha(body);assert(!artBodies.has(bodyDigest));artBodies.add(bodyDigest);
 }
}
assert.equal(digests.size,21);assert.equal(artBodies.size,21);
for(const f of ['directions.html','culture.html']){const html=read(f);assert(html.includes('archive-renderer.js'));assert(html.includes('archive-data.json'))}
console.log('PASS: 21 deterministic, distinct cultural and forensic studies; full archival references, metadata, original SVG and prior plate digest verification.');
