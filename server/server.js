'use strict'
const http=require('node:http'),fs=require('node:fs'),path=require('node:path')
const {randomBytes,scrypt,timingSafeEqual,createHash}=require('node:crypto')
const {validate,web}=require('./core')
const {checkKit}=require('./sdk')
const secret=()=>randomBytes(24).toString('hex')
const limit=20*1024*1024
function check(ok,msg='Access denied'){if(!ok)throw Error(msg)}
function name(s){check(typeof s==='string'&&s.trim()&&s.length<=90,'Enter a name up to 90 characters.');return s.trim()}
function user(s){check(typeof s==='string'&&/^[a-z][a-z0-9_-]{2,31}$/i.test(s),'Use a username of 3–32 letters, numbers, _ or -, beginning with a letter.');return s.toLowerCase()}
function derive(password,salt){
 return new Promise((resolve,reject)=>scrypt(password,salt,64,{N:131072,r:8,p:1,maxmem:192*1024*1024},(err,key)=>err?reject(err):resolve(key)))
}
function service(file,{origin='http://127.0.0.1:4310',code=secret()}={}){
 const secure=origin.startsWith('https://')
 check(new URL(origin).origin===origin&&(secure||/^http:\/\/127\.0\.0\.1:\d+$/.test(origin)),'Remote hosting requires a valid HTTPS origin.')
 const cookie=secure?'__Host-sk_canvas_zk_studios':'sk_canvas_zk_studios_local'
 let db=fs.existsSync(file)?JSON.parse(fs.readFileSync(file,'utf8')):{users:[],rooms:[],market:[]}
 check(Array.isArray(db.users),'Use a fresh v1 database. Import old project JSON in Studio.')
 const sessions=new Map(),listeners=new Set(),presence=new Map(),rates=new Map()
 function endSession(key){
 sessions.delete(key);presence.delete(key)
 for(const wake of [...listeners])if(wake.session===key)wake()
 }
 let working=0
 function persist(next){
 const data=JSON.stringify(next)
 check(Buffer.byteLength(data)<200*1024*1024,'Storage full. Back up the data directory.')
 fs.writeFileSync(file+'.tmp',data,{mode:0o600,flush:true})
 fs.renameSync(file+'.tmp',file);db=next
 for(const wake of [...listeners])wake()
 }
 const member=(r,u)=>r.members.find(m=>m.user===u)?.role
 function current(key){
 const s=sessions.get(key)
 check(s&&s.until>Date.now(),'Sign in again.')
 return s.user
 }
 async function login(body,ip){
 const now=Date.now()
 for(const [id,item] of rates)if(item.until<=now)rates.delete(id)
 for(const [id,item] of sessions)if(item.until<=now)endSession(id)
 const rate=rates.get(ip)||{count:0,until:now+60000};rates.set(ip,rate)
 check(++rate.count<=12&&working<2,'Please wait before trying again.')
 const u=user(body.username),pw=body.password,reg=body.op==='register'
 check(typeof pw==='string'&&pw.length>=12&&pw.length<=128,'Use 12–128 password characters.')
 const found=db.users.find(a=>a.user===u)
 if(reg)check(body.code===code&&!found,'Check the registration code or choose another username.')
 const salt=found?.salt||secret()
 working++;let hash
 try{hash=await derive(pw,salt)}finally{working--}
 if(reg){
 check(!db.users.some(a=>a.user===u))
 persist({...db,users:[...db.users,{user:u,salt,hash:hash.toString('hex')}]})
 }else check(found&&timingSafeEqual(hash,Buffer.from(found.hash,'hex')),'Incorrect username or password.')
 check(sessions.size<4096,'Session limit reached.')
 const key=secret();sessions.set(key,{user:u,until:Date.now()+8*3600000})
 return {key,user:u}
 }
 function run(body,key){
 const u=current(key),{op,token}=body
 if(op==='logout'){endSession(key);return {}}
 if(op==='me')return {user:u,rooms:db.rooms.filter(r=>member(r,u)).map(r=>({id:r.id,name:r.name,role:member(r,u)}))}
 if(op==='export'){
 check(['React','Vue','HTML'].includes(body.target))
 return {source:web(validate(body.project),body.target)}
 }
 if(op==='create'){
 const r={id:secret(),name:name(body.name),members:[{user:u,role:'owner'}],project:validate(body.project),rev:1,releases:[]}
 persist({...db,rooms:[...db.rooms,r]});return run({op:'read',token:r.id},key)
 }
 if(body.account)check(body.account===u,'Sign in again.')
 const room=db.rooms.find(r=>r.id===token),role=room&&member(room,u)
 check(role,'Workspace access unavailable.')
 const owner=role==='owner',replace=r=>persist({...db,rooms:db.rooms.map(a=>a===room?r:a)})
 if(op==='read')return {id:room.id,name:room.name,role,rev:room.rev,project:room.project}
 if(op==='state')return {role,rev:room.rev}
 if(op==='wait')return {rev:room.rev,role}
 if(op==='members')return {role,members:room.members}
 if(op==='member'){
 const target=user(body.username)
 check(owner&&target!==u&&['editor','viewer','remove'].includes(body.role))
 check(db.users.some(a=>a.user===target),'Ask this user to register on this server first.')
 const members=room.members.filter(m=>m.user!==target)
 if(body.role!=='remove')members.push({user:target,role:body.role})
 replace({...room,members});return {members}
 }
 if(op==='cursor'){
 const now=Date.now()
 for(const [id,v] of presence)if(now-v.time>4200||!sessions.has(id)||sessions.get(id).until<=now)presence.delete(id)
 const {x,y}=body
 presence.set(key,{user:u,token,time:now,x:Number.isFinite(x)?Math.round(x):null,y:Number.isFinite(y)?Math.round(y):null})
 return [...presence.values()].filter(v=>v.token===token&&v.user!==u&&member(room,v.user)).map(({user,x,y})=>({user,x,y}))
 }
 if(op==='write'){
 check(role!=='viewer')
 if(body.rev!==room.rev)return {conflict:true}
 replace({...room,project:validate(body.project),rev:room.rev+1});return {rev:room.rev+1}
 }
 if(op==='browse')return db.market.map(({kit,roomId,...entry})=>({...entry,own:roomId===token&&owner}))
 if(op==='install'){
 const item=db.market.find(a=>a.id===body.id);check(item,'Listing unavailable.');return item.kit
 }
 if(op==='publish'){
 check(owner)
 const kit=checkKit(body.kit)
 check(JSON.stringify(kit).length<6000000,'Listing exceeds 6 MB.')
 check(!db.market.some(a=>a.roomId===token&&a.name===kit.name&&a.version===kit.version),'Choose a new version.')
 const item={id:secret(),name:kit.name,version:kit.version,author:u+' / '+room.name,roomId:token,license:name(body.license),type:'Kit',kit}
 persist({...db,market:[item,...db.market]});return {id:item.id}
 }
 if(op==='unpublish'){
 check(owner&&db.market.some(a=>a.id===body.id&&a.roomId===token))
 persist({...db,market:db.market.filter(a=>a.id!==body.id)});return {}
 }
 if(op==='releases')return {active:room.active,items:room.releases.map(({html,...item})=>item)}
 if(op==='deploy'){
 check(owner&&body.rev===room.rev,'Only the owner can deploy a synchronized revision.')
 const html=web(room.project,'HTML')
 check(Buffer.byteLength(html)<=limit,'Release exceeds 20 MB.')
 const item={id:secret(),rev:room.rev,label:name(body.label),html,time:new Date().toISOString()}
 replace({...room,active:item.id,releases:[item,...room.releases].slice(0,5)});return {id:item.id}
 }
 if(op==='activate'){
 check(owner&&(body.id===null||room.releases.some(r=>r.id===body.id)))
 replace({...room,active:body.id});return {}
 }
 if(op==='site'){
 const release=room.releases.find(a=>a.id===room.active);check(release,'No active release.');return release.html
 }
 throw Error('Unknown operation.')
 }
 function handler(req,res){
 res.setHeader('Cache-Control','no-store')
 res.setHeader('X-Content-Type-Options','nosniff')
 res.setHeader('Referrer-Policy','no-referrer')
 res.setHeader('X-Frame-Options','DENY')
 res.setHeader('Permissions-Policy','camera=(), microphone=(), geolocation=()')
 res.setHeader('Cross-Origin-Resource-Policy','same-origin')
 const key=(req.headers.cookie||'').split(';').map(v=>v.trim()).find(v=>v.startsWith(cookie+'='))?.split('=')[1]
 function send(status,value){res.writeHead(status,{'Content-Type':'application/json'});res.end(JSON.stringify(value))}
 function page(html,site){
 const script=html.slice(html.indexOf('<script>')+8,html.lastIndexOf('</script>')).replace(/\r\n?/g,'\n')
 const hash=createHash('sha256').update(script).digest('base64')
 res.setHeader('Content-Security-Policy',"default-src 'none'; base-uri 'none'; object-src 'none'; frame-ancestors 'none'; form-action 'none'; img-src data:; font-src data:; style-src 'unsafe-inline'; script-src 'sha256-"+hash+"'; "+(site?"sandbox allow-scripts allow-modals;":"connect-src 'self'"))
 res.writeHead(200,{'Content-Type':'text/html; charset=utf-8'});res.end(html)
 }
 if(req.headers.host!==new URL(origin).host)return send(403,{error:'Unexpected host.'})
 if(req.method==='GET'&&!req.url.startsWith('/app/')){
 const root=path.resolve(__dirname,'../studio/build/web')
 let item
 try{item=decodeURIComponent(new URL(req.url,origin).pathname)}catch{return send(400,{error:'Bad URL'})}
 const filename=path.resolve(root,'.'+(item==='/'?'/index.html':item))
 if(!filename.startsWith(root+path.sep)||!fs.existsSync(filename)||!fs.statSync(filename).isFile()||!fs.realpathSync(filename).startsWith(fs.realpathSync(root)+path.sep))return send(404,{error:'Build the Flutter web client first.'})
 const mime={'.html':'text/html; charset=utf-8','.js':'text/javascript','.mjs':'text/javascript','.wasm':'application/wasm','.json':'application/json','.css':'text/css','.png':'image/png','.ttf':'font/ttf','.woff2':'font/woff2','.svg':'image/svg+xml','.ico':'image/x-icon'}
 if(filename.endsWith('.map'))return send(404,{error:'Not served'})
 res.writeHead(200,{'Content-Type':mime[path.extname(filename)]||'application/octet-stream'})
 fs.createReadStream(filename).on('error',()=>res.destroy()).pipe(res);return
 }
 if(req.method==='GET'&&/^\/app\/[a-f0-9]{48}$/.test(req.url)){
 try{return page(run({op:'site',token:req.url.slice(5)},key),true)}catch{return send(403,{error:'Sign in as a workspace member and check the active release.'})}
 }
 if(req.method!=='POST'||req.url!=='/api'||(req.headers['content-type']||'').split(';')[0]!=='application/json'||req.headers.origin!==origin)return send(403,{error:'Invalid origin or request.'})
 let bytes=0,parts=[]
 req.on('data',c=>{bytes+=c.length;if(bytes<=limit)parts.push(c)})
 req.on('end',async()=>{
 try{
 check(bytes<=limit,'Request exceeds 20 MB.')
 const body=JSON.parse(Buffer.concat(parts).toString('utf8'))
 const setCookie=(value,ttl)=>res.setHeader('Set-Cookie',cookie+'='+value+'; Path=/; HttpOnly; SameSite=Strict; Max-Age='+ttl+(secure?'; Secure':''))
 if(['login','register'].includes(body.op)){
 const session=await login(body,req.socket.remoteAddress)
 if(key)endSession(key)
 setCookie(session.key,28800);return send(200,{user:session.user})
 }
 const result=run(body,key)
 if(body.op==='logout')setCookie('',0)
 if(body.op==='wait'&&body.rev===result.rev&&body.role===result.role){
 check(listeners.size<1024&&[...listeners].filter(w=>w.session===key).length<12,'Too many concurrent tabs. Close unused tabs.')
 const cleanup=()=>{clearTimeout(timer);listeners.delete(wake)}
 const wake=()=>{cleanup();try{send(200,run(body,key))}catch(e){send(403,{error:e.message})}}
 wake.session=key;const timer=setTimeout(wake,18000);listeners.add(wake);res.on('close',cleanup)
 }else send(200,result)
 }catch(e){send(400,{error:e.code||e instanceof TypeError||e instanceof SyntaxError?'Cannot process request.':e.message})}
 })
 }
 return {handler}
}
if(require.main===module){
 const envFile=path.join(__dirname,'.env')
 if(fs.existsSync(envFile))process.loadEnvFile(envFile)
 const {port,origin,data,key,cert,code,configured}=require('./config')(process.env)
 fs.mkdirSync(path.dirname(data),{recursive:true,mode:0o700})
 const app=service(data,{origin,code})
 const direct=!!key
 const listener=direct?require('node:https').createServer({key:fs.readFileSync(key),cert:fs.readFileSync(cert),minVersion:'TLSv1.2'},app.handler):http.createServer(app.handler)
 listener.listen(port,direct?new URL(origin).hostname:'127.0.0.1',()=>console.log('SK_canvas_ZK_studios • '+origin+(configured?'\nRegistration code supplied privately.':process.stdout.isTTY?'\nTemporary registration code • '+code:'\nSet SK_CANVAS_ZK_STUDIOS_REGISTRATION_FILE or SK_CANVAS_ZK_STUDIOS_REGISTRATION_CODE to register users.')))
}
module.exports=service
