// Administrative operator tool. Default is preview only. Never reads session or
// vocabulary payloads. Requires a separately verified request and an exact UID
// to execute. Credentials remain in the existing Firebase CLI credential store.
'use strict';
const fs=require('node:fs'),path=require('node:path'),{randomUUID}=require('node:crypto');
const {PROJECT,emailHash,rootFor,validatePlan,validatePaths,executeDeletion}=require('./account-deletion-core.cjs');
const workspace=path.resolve(__dirname,'..');
const cli=name=>require(path.join(workspace,'.local-tools/node_modules/firebase-tools/lib',name));
const base=`projects/${PROJECT}/databases/(default)/documents`;
const encodePath=value=>value.split('/').map(encodeURIComponent).join('/');
const now=()=>new Date().toISOString();
const field=value=>typeof value==='number'?{integerValue:String(value)}:{stringValue:String(value)};
const unpack=doc=>doc?Object.fromEntries(Object.entries(doc.fields||{}).map(([k,v])=>[k,v.integerValue!==undefined?Number(v.integerValue):(v.stringValue??v.timestampValue)])):null;
function parseArgs(args){
 const result={};const flags=new Set(['execute','verified-request','purge-marker']);
 for(let i=0;i<args.length;i++){
  const key=args[i].replace(/^--/,'');
  if(!['email','plan','confirm-uid',...flags].includes(key)||!args[i].startsWith('--')||key in result)throw Error('invalid-arguments');
  result[key]=flags.has(key)?true:args[++i];
  if(result[key]===undefined)throw Error('missing-argument');
 }
 return result;
}
function planPath(uid){
 if(!/^[A-Za-z0-9_-]{1,128}$/.test(uid))throw Error('invalid-user');
 return path.join(workspace,'.local-tools/deletion-plans',`${uid}.json`);
}
async function main(args){
 const {configstore}=cli('configstore'),{requireAuth}=cli('requireAuth'),{Client}=cli('apiv2');
 await requireAuth({project:PROJECT,user:configstore.get('user'),tokens:configstore.get('tokens')});
 const db=new Client({urlPrefix:'https://firestore.googleapis.com',apiVersion:'v1'});
 const auth=new Client({urlPrefix:'https://identitytoolkit.googleapis.com',apiVersion:'v1'});
 const post=(client,url,body)=>client.post(url,body,{skipLog:{body:true}});
 const authCall=(action,body)=>post(auth,`projects/${PROJECT}/accounts:${action}`,body);
 async function get(name){try{return (await db.get(encodePath(name))).body;}catch(e){if(e.status===404)return null;throw e;}}
 async function lookup(uid){return (await authCall('lookup',{localId:[uid]})).body.users?.[0]||null;}
 const jobName=uid=>`${base}/accountDeletionJobsV1/${uid}`;
 async function inventory(plan){
  const root=rootFor(plan),names=[];let after;
  while(true){
   const query={structuredQuery:{from:[{allDescendants:true}],select:{fields:[{fieldPath:'__name__'}]},orderBy:[{field:{fieldPath:'__name__'}}],limit:50,
    ...(after?{startAt:{values:[{referenceValue:after}],before:false}}:{})}};
   const rows=(await post(db,encodePath(root)+':runQuery',query)).body.filter(r=>r.document).map(r=>r.document.name);
   validatePaths(plan,rows);names.push(...rows);
   if(names.length>50000)throw Error('inventory-limit');
   if(rows.length<50)break;
   if(rows.at(-1)===after)throw Error('inventory-cursor-stalled');after=rows.at(-1);
  }
  // Read only a nonexistent field so root contents are never downloaded.
  let rootExists=false;
  try{rootExists=!!(await db.get(encodePath(root),{queryParams:{'mask.fieldPaths':'deletionInventoryProjectionOnly'}})).body;}catch(e){if(e.status!==404)throw e;}
  if(rootExists)names.push(root);
  return validatePaths(plan,names);
 }
 async function writeJob(plan,changes,{create=false,lease}={}){
  const name=jobName(plan.uid),before=await get(name),data=unpack(before);
  if(lease&&data?.lease!==lease)throw Error('deletion-lease-changed');
  if(create&&data){
   if(data.mode!=='manual'||data.emailHash!==plan.emailHash||data.accountCreatedAt!==plan.accountCreatedAt)throw Error('different-deletion-job');
   if(Date.parse(data.leaseUntil||'')>Date.now())throw Error('deletion-already-running');
  }
  const values={...data,...changes};
  if(create&&data?.requestedAt)values.requestedAt=data.requestedAt;
  const fields=Object.fromEntries(Object.entries(values).map(([k,v])=>[k,field(v)]));
  await post(db,`projects/${PROJECT}/databases/(default)/documents:commit`,{writes:[{update:{name,fields},currentDocument:before?{updateTime:before.updateTime}:{exists:false}}]});
 }
 if(args.email){
  if(args.execute||args.plan||args['purge-marker']||args['verified-request']||args['confirm-uid'])throw Error('preview-email-only');
  const email=args.email.trim();if(email.length>254||! /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email))throw Error('invalid-email');
  const users=(await authCall('lookup',{email:[email]})).body.users||[];
  if(users.length!==1)throw Error('registered-account-not-found');const user=users[0];
  if(emailHash(user.email)!==emailHash(email))throw Error('account-lookup-mismatch');
  const plan=validatePlan({schemaVersion:1,project:PROJECT,database:'(default)',uid:user.localId,emailHash:emailHash(user.email),accountCreatedAt:String(user.createdAt),plannedAt:now()});
  const documents=await inventory(plan);plan.previewDocumentCount=documents.length;
  const file=planPath(plan.uid);fs.mkdirSync(path.dirname(file),{recursive:true});fs.writeFileSync(file,JSON.stringify(plan,null,2)+'\n',{mode:0o600});
  console.log(JSON.stringify({mode:'preview-only',uid:plan.uid,documents:documents.length,plan:file,deleted:false}));return;
 }
 if(!args.plan)throw Error('use-email-for-preview-or-plan-for-explicit-execution');
 const requested=path.resolve(args.plan),plan=validatePlan(JSON.parse(fs.readFileSync(requested,'utf8')));
 if(requested!==planPath(plan.uid))throw Error('plan-must-be-in-private-deletion-plans-directory');
 if(!args.execute){console.log(JSON.stringify({mode:'preview-only',uid:plan.uid,documents:(await inventory(plan)).length,deleted:false}));return;}
 if(args['confirm-uid']!==plan.uid||!args['verified-request'])throw Error('verified-request-and-exact-uid-required');
 if(args['purge-marker']){
  const name=jobName(plan.uid),doc=await get(name),data=unpack(doc);
  if(!data){
   if(await lookup(plan.uid)||(await inventory(plan)).length)throw Error('marker-not-safe-to-remove');
   fs.unlinkSync(requested);console.log(JSON.stringify({status:'completed-marker-removed',uid:plan.uid,privatePlanRemoved:true,alreadyAbsent:true}));return;
  }
  if(!data||data.mode!=='manual'||data.status!=='complete'||data.emailHash!==plan.emailHash||data.accountCreatedAt!==plan.accountCreatedAt||!Number.isFinite(Date.parse(data.completedAt))||Date.now()-Date.parse(data.completedAt)<86400000||await lookup(plan.uid)||(await inventory(plan)).length)throw Error('marker-not-safe-to-remove');
  await post(db,`projects/${PROJECT}/databases/(default)/documents:commit`,{writes:[{delete:name,currentDocument:{updateTime:doc.updateTime}}]});
  fs.unlinkSync(requested);
  console.log(JSON.stringify({status:'completed-marker-removed',uid:plan.uid,privatePlanRemoved:true}));return;
 }
 const service={lookup,inventory,readJob:async uid=>unpack(await get(jobName(uid))),
  claim:async p=>{const lease=randomUUID();await writeJob(p,{schemaVersion:1,mode:'manual',status:'running',emailHash:p.emailHash,accountCreatedAt:p.accountCreatedAt,requestedAt:now(),lease,leaseUntil:new Date(Date.now()+1800000).toISOString()},{create:true});return lease;},
  renew:async(p,lease)=>writeJob(p,{leaseUntil:new Date(Date.now()+1800000).toISOString()},{lease}),
  disable:async uid=>authCall('update',{localId:uid,disableUser:true,validSince:Math.floor(Date.now()/1000)}),
  deleteBatch:async names=>post(db,`projects/${PROJECT}/databases/(default)/documents:commit`,{writes:names.map(name=>({delete:name}))}),
  deleteAuth:async uid=>{try{await authCall('delete',{localId:uid});}catch(e){if(e.status!==400||!String(e.message).includes('USER_NOT_FOUND'))throw e;}},
  complete:async(p,lease)=>writeJob(p,{status:'complete',completedAt:now(),leaseUntil:now()},{lease}),
  failed:async(p,lease)=>writeJob(p,{status:'retrying',leaseUntil:new Date(0).toISOString()},{lease})};
 const result=await executeDeletion(plan,service,{confirmedUid:args['confirm-uid'],verifiedRequest:args['verified-request']});
 console.log(JSON.stringify({...result,uid:plan.uid}));
}
if(require.main===module){
 main(parseArgs(process.argv.slice(2))).catch(error=>{console.error(JSON.stringify({status:'not-completed',reason:/^[a-z-]+$/.test(error.message)?error.message:'operator-check-failed',httpStatus:error.status||undefined}));process.exitCode=1;});
}
module.exports={parseArgs};
