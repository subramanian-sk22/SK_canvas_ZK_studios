const fs=require('node:fs'),path=require('node:path'),os=require('node:os'),assert=require('node:assert/strict')
const {EventEmitter}=require('node:events')
const service=require('./server'),sdk=require('./sdk')
const {prepare,starter,pack,addPack,checkPack,merge,web,dart}=require('./core')
const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'sk_canvas_zk_studios-rc-')),file=path.join(tmp,'studio-data.json')
const origin='https://test.invalid',code='fixture-code'
let {handler}=service(file,{origin,code})
function client(){
 let cookie=''
 return async (body={},signal,url='/api',src=origin)=>new Promise((resolve,reject)=>{
 const req=Object.assign(new EventEmitter(),{method:url==='/api'?'POST':'GET',url,socket:{remoteAddress:'127.0.0.1'},headers:{cookie,host:'test.invalid',origin:src,'content-type':'application/json'}})
 const headers={}
 const res=Object.assign(new EventEmitter(),{setHeader(k,v){headers[k]=v;if(k==='Set-Cookie')cookie=v.split(';')[0]},writeHead(status){this.status=status},end(s){resolve({ok:this.status===200,status:this.status,headers,text:s,json:async()=>JSON.parse(s)})}})
 signal?.addEventListener('abort',()=>{res.emit('close');reject(new DOMException('Aborted','AbortError'))},{once:true})
 handler(req,res);req.emit('data',Buffer.from(JSON.stringify(body)));req.emit('end')
 })
}
async function ok(p){const r=await p;assert.equal(r.ok,true,r.text.slice(0,200));return r.json()}
async function denied(p){const r=await p;assert.equal(r.ok,false)}
async function main(){
 const a=client(),b=client(),v=client(),outside=client()
 const password='fixture-password-427!'
 const reg=username=>({op:'register',username,password,code})
 await denied(a({...reg('alice'),code:''}))
 await denied(a({op:'me'}))
 await denied(a(reg('alice'),null,'/api','https://wrong.invalid'))
 const first=await a(reg('alice'));assert.ok(first.ok)
 for(const attr of ['HttpOnly','SameSite=Strict','Secure'])assert.ok(first.headers['Set-Cookie'].includes(attr))
 await ok(b(reg('bob')));await ok(v(reg('viewer')));await ok(outside(reg('outsider')))
 assert.ok(!fs.readFileSync(file,'utf8').includes(password))
 for(const target of ['HTML','React','Vue']){
  const out=await ok(a({op:'export',target,project:starter()}))
  assert.ok(out.source.includes('Start session'))
 }
  const p=prepare(starter())
 p.assets.fontkey={name:'Test.ttf',kind:'font',data:'data:font/ttf;base64,AAAA'}
 p.assets.imagekey={name:'Star',kind:'icon',data:'data:image/png;base64,AAAB'}
 p.blocks[0].fontId='fontkey';p.blocks[0].iconId='imagekey'
 const bundle=JSON.parse(JSON.stringify(pack(p,0,'My star')))
 const q=addPack(prepare(starter()),bundle)
 assert.deepEqual(q.assets[q.blocks.at(-1).iconId],p.assets.imagekey)
 assert.ok(web(q,'HTML').includes('data:font/ttf'))
 assert.ok(dart(q).includes('FontLoader'))
 assert.ok(dart(q).includes('Image.memory'))
 assert.throws(()=>checkPack({...bundle,assets:{}}))
 const one=await ok(a({op:'create',name:'One',project:p})),two=await ok(outside({op:'create',name:'Two',project:prepare(starter())}))
 const token=one.id
 const req=(c,op,extra={})=>c({op,token,...extra})
 await denied(req(outside,'read'))
 await denied(req(b,'member',{username:'bob',role:'editor'}))
 await ok(req(a,'member',{username:'bob',role:'editor'}))
 await ok(req(a,'member',{username:'viewer',role:'viewer'}))
 await denied(req(v,'write',{rev:1,project:p}));await denied(req(b,'deploy',{label:'bad',rev:1}))
 await ok(req(a,'cursor',{x:8,y:9}));assert.equal((await ok(req(b,'cursor')))[0].x,8)
 assert.equal((await ok(req(outside,'cursor',{token:two.id}))).length,0)
 await denied(req(b,'write',{account:'alice',rev:1,project:p}))
 const roleWait=req(b,'wait',{rev:1,role:'editor'})
 await ok(req(a,'member',{username:'bob',role:'viewer'}))
 assert.equal((await ok(roleWait)).role,'viewer')
 await denied(req(b,'write',{rev:1,project:p}))
 await ok(req(a,'member',{username:'bob',role:'editor'}))
 const waiting=req(v,'wait',{rev:1,role:'viewer'})
 const next=structuredClone(p);next.blocks[0].x=55
 await ok(req(b,'write',{rev:1,project:next}))
 assert.equal((await ok(waiting)).rev,2)
 assert.ok((await ok(req(a,'write',{rev:1,project:p}))).conflict)
 const kit=sdk.makeKit('Stars','1.2.3',[bundle],[sdk.styleOf(p.blocks[0])])
 assert.throws(()=>sdk.checkKit({...kit,version:'invalid'}))
 assert.equal(sdk.insertKit(q,kit).blocks.length,q.blocks.length+1)
 await denied(req(b,'publish',{kit,license:'Test'}))
 const entry=await ok(req(a,'publish',{kit,license:'Test'}))
 await denied(req(a,'publish',{kit,license:'Test'}))
 const other={id:entry.id,token:two.id}
 assert.deepEqual(await ok(req(outside,'install',other)),kit)
 await denied(req(outside,'unpublish',other))
 await ok(req(a,'unpublish',{id:entry.id}))
 await denied(req(outside,'install',other))
 const release=await ok(req(a,'deploy',{rev:2,label:'First'}))
 const route='/app/'+token
 await denied(outside({},null,route))
 const site=await v({},null,route)
 assert.ok(site.ok&&site.headers['Content-Security-Policy'].includes('sandbox'))
 await ok(req(a,'write',{rev:2,project:p}))
 await ok(req(a,'deploy',{rev:3,label:'Second'}))
 assert.notEqual((await b({},null,route)).text,site.text)
 await ok(req(a,'activate',{id:release.id}))
 assert.equal((await b({},null,route)).text,site.text)
 await ok(req(a,'activate',{id:null}));await denied(v({},null,route))
 const pending=req(v,'wait',{rev:3,role:'viewer'})
 await ok(req(a,'member',{username:'viewer',role:'remove'}));await denied(pending);await denied(req(v,'read'))
 await denied(req(v,'cursor',{x:11,y:21}))
 await denied(req(v,'releases'))
 console.log('Passed: role downgrade, pending request revocation, cross-account guard, response policies')
 console.log('Passed: registration, session flags, origins, roles, cursor isolation, assets, kit marketplace, private releases, rollback, removal')
 const state=await ok(req(b,'state'))
 assert.equal(state.role,'editor')
 await ok(req(b,'write',{rev:state.rev,project:next}))
  const latest=await ok(req(a,'read'))
 const beforeLogout=req(a,'wait',{rev:latest.rev,role:'owner'})
 await ok(req(a,'logout'));await denied(beforeLogout);await denied(req(a,'read'))
 handler=service(file,{origin,code}).handler
 await denied(req(b,'read'))
 await ok(b({op:'login',username:'bob',password}));assert.ok((await ok(req(b,'read'))).rev>3)
 console.log('Passed: Flutter client state endpoint, web adapters, logout, restart, sign-in and persistence')
}
const deadline=new Promise((_,reject)=>setTimeout(()=>reject(Error('Team tests timed out')),20000))
Promise.race([main(),deadline]).catch(e=>{console.error(e);process.exitCode=1}).finally(()=>{fs.rmSync(tmp,{recursive:true,force:true});process.exit(process.exitCode||0)})
