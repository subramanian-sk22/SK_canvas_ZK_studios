'use strict'
const fs=require('node:fs'), path=require('node:path'),crypto=require('node:crypto')
function config(env,root=__dirname){
 env={...env}
 for(const k of Object.keys(env)){
  if(k.startsWith('BOGAN_'))env[k.replace('BOGAN_','SK_CANVAS_ZK_STUDIOS_')]??=env[k]
 }
 const port=Number(env.PORT||4310)
 if(!Number.isInteger(port)||port<1||port>65535)throw Error('PORT must be from 1 to 65535.')
 const origin=env.SK_CANVAS_ZK_STUDIOS_ORIGIN||'http://127.0.0.1:'+port
 const url=new URL(origin)
 if(origin!==url.origin||(!origin.startsWith('https://')&&origin!=='http://127.0.0.1:'+port))throw Error('Use a bare HTTPS origin for remote access.')
 const file=p=>path.resolve(root,p)
 const data=file(env.SK_CANVAS_ZK_STUDIOS_DATA_FILE||'studio-data.json')
 if(!data.endsWith('.json'))throw Error('SK_CANVAS_ZK_STUDIOS_DATA_FILE must be a dedicated JSON file.')
 const key=env.SK_CANVAS_ZK_STUDIOS_TLS_KEY,cert=env.SK_CANVAS_ZK_STUDIOS_TLS_CERT
 if((key||cert)&&!(key&&cert&&url.protocol==='https:'))throw Error('Set both TLS file paths and SK_CANVAS_ZK_STUDIOS_ORIGIN with HTTPS.')
 if(env.SK_CANVAS_ZK_STUDIOS_REGISTRATION_CODE&&env.SK_CANVAS_ZK_STUDIOS_REGISTRATION_FILE)throw Error('Choose one registration code source.')
 const configured=!!(env.SK_CANVAS_ZK_STUDIOS_REGISTRATION_CODE||env.SK_CANVAS_ZK_STUDIOS_REGISTRATION_FILE)
 const code=env.SK_CANVAS_ZK_STUDIOS_REGISTRATION_FILE?fs.readFileSync(file(env.SK_CANVAS_ZK_STUDIOS_REGISTRATION_FILE),'utf8').trim():env.SK_CANVAS_ZK_STUDIOS_REGISTRATION_CODE||crypto.randomBytes(24).toString('hex')
 if(!/^[!-~]{24,128}$/.test(code))throw Error('Registration code must contain 24–128 printable non-space ASCII characters.')
 return {port,origin,data,key:key&&file(key),cert:cert&&file(cert),code,configured}
}
module.exports=config
