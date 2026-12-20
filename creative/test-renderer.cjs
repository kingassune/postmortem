/* Offline renderer tests. Requires Node.js and Python 3 (standard library). */
const fs=require('node:fs'),vm=require('node:vm'),crypto=require('node:crypto'),assert=require('node:assert/strict'),cp=require('node:child_process'),path=require('node:path');
const html=fs.readFileSync(path.join(__dirname,'index.html'),'utf8');
const code=html.split('<script>')[1].split('</script>')[0];new vm.Script(code);
const core=code.split('const $=')[0];const c=vm.createContext({});vm.runInContext(core+';this.artwork=artwork;this.imageParts=imageParts;this.fingerprint=fingerprint;this.geometry=geometry;this.STYLES=STYLES;',c);
const baseline=process.argv[2]?vm.createContext({}):null;if(baseline){const prev=fs.readFileSync(process.argv[2],'utf8').split('<script>')[1].split('const $=')[0];vm.runInContext(prev+';this.artwork=artwork;this.STYLES=STYLES;',baseline)}
const seen=new Set(),fps=new Set();let count=0;
const py=cp.spawn('python3',['-c','import sys,xml.etree.ElementTree as E\nn=0\nfor line in sys.stdin:\n E.fromstring(line);n+=1\nprint(n)'],{stdio:['pipe','pipe','inherit']});
let output='';py.stdout.on('data',x=>output+=x);const done=new Promise((res,rej)=>py.on('exit',x=>x===0?res():rej(Error('XML parser failed: '+x))));
(async()=>{for(let f=0;f<256;f++){let fp=c.fingerprint(f);assert.match(fp,/^[0-9a-f]{64}$/);assert(!fps.has(fp));fps.add(fp);for(let s=0;s<c.STYLES.length;s++)for(let r=0;r<8;r++){let a=c.artwork(f,r,s),p=c.imageParts(f,r,s);assert.equal(a,c.artwork(f,r,s));if(baseline&&s<baseline.STYLES.length)assert.equal(a,baseline.artwork(f,r,s),'prior study changed');const h=crypto.createHash('sha256').update(p).digest('hex');assert(!seen.has(h),'duplicate composition');seen.add(h);count++;if(!py.stdin.write(a+'\n'))await new Promise(res=>py.stdin.once('drain',res));}}
py.stdin.end();await done;assert.equal(Number(output),count);console.log(count+' unique composition bodies, deterministic byte output, valid XML; '+fps.size+' unique synthetic fingerprints.');console.log('Full browser JS syntax: PASS.');if(baseline)console.log('All '+(256*8*baseline.STYLES.length)+' prior SVGs are byte-identical.');})().catch(e=>{console.error(e);py.kill();process.exitCode=1});
