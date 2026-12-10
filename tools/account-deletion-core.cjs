'use strict';
const {createHash}=require('node:crypto');
const PROJECT='germanreminderapp';
const emailHash=email=>createHash('sha256').update(email.trim().toLowerCase()).digest('hex');
function validatePlan(plan){
 if(plan?.schemaVersion!==1||plan.project!==PROJECT||plan.database!=='(default)'||
   !/^[A-Za-z0-9_-]{1,128}$/.test(plan.uid)||! /^[a-f0-9]{64}$/.test(plan.emailHash)||
   !/^\d{1,20}$/.test(plan.accountCreatedAt)||!Number.isFinite(Date.parse(plan.plannedAt)))throw Error('invalid-deletion-plan');
 return plan;
}
function rootFor(plan){validatePlan(plan);return `projects/${PROJECT}/databases/(default)/documents/User/${plan.uid}`;}
function validatePaths(plan,names){
 const root=rootFor(plan);
 if(names.length>50000||new Set(names).size!==names.length||names.some(n=>typeof n!=='string'||(n!==root&&!n.startsWith(root+'/'))))throw Error('unsafe-deletion-target');
 return names;
}
function verifyBinding(plan,user,job){
 validatePlan(plan);
 if(user){
  if(user.localId!==plan.uid||emailHash(user.email||'')!==plan.emailHash||String(user.createdAt)!==plan.accountCreatedAt)throw Error('account-changed-since-preview');
 }else if(!job||job.mode!=='manual'||job.emailHash!==plan.emailHash||job.accountCreatedAt!==plan.accountCreatedAt){
  throw Error('missing-verified-deletion-job');
 }
}
async function executeDeletion(plan,service,{confirmedUid,verifiedRequest}={}){
 validatePlan(plan);
 if(confirmedUid!==plan.uid||verifiedRequest!==true)throw Error('verified-request-and-exact-uid-required');
 const [user,job]=await Promise.all([service.lookup(plan.uid),service.readJob(plan.uid)]);
 verifyBinding(plan,user,job);
 if(job?.status==='complete'&&!user&&(await service.inventory(plan)).length===0)
  return {status:'complete',alreadyComplete:true};
 const lease=await service.claim(plan);
 try{
  if(user)await service.disable(plan.uid);
  const names=validatePaths(plan,await service.inventory(plan));
  for(let i=0;i<names.length;i+=250){
   await service.renew(plan,lease);
   await service.deleteBatch(names.slice(i,i+250));
  }
  if((await service.inventory(plan)).length)throw Error('user-documents-still-present');
  await service.renew(plan,lease);
  await service.deleteAuth(plan.uid);
  if(await service.lookup(plan.uid))throw Error('auth-account-still-present');
  await service.complete(plan,lease);
  return {status:'complete',documentsDeleted:names.length};
 }catch(error){
  try{await service.failed(plan,lease);}catch(_){}
  throw error;
 }
}
module.exports={PROJECT,emailHash,validatePlan,validatePaths,verifyBinding,rootFor,executeDeletion};
