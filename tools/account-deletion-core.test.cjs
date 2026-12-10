'use strict';
const {test}=require('node:test'),assert=require('node:assert/strict');
const {emailHash,rootFor,validatePlan,validatePaths,executeDeletion}=require('./account-deletion-core.cjs');
const {parseArgs}=require('./process-account-deletion.cjs');
const plan={schemaVersion:1,project:'germanreminderapp',database:'(default)',uid:'alice',emailHash:emailHash('alice@example.test'),accountCreatedAt:'123',plannedAt:'2026-11-29T12:00:00Z'};
const confirmed={confirmedUid:'alice',verifiedRequest:true};
function fixture(){
 const calls=[];let user={localId:'alice',email:'alice@example.test',createdAt:'123'},job=null;
 let docs=[rootFor(plan),rootFor(plan)+'/cloudRecordsV1/one',rootFor(plan)+'/personalWordsV1/word/nested/record'];
 let fail=null,remainingAfterDelete=false;
 return {calls,set fail(value){fail=value;},get user(){return user;},set user(value){user=value;},get job(){return job;},set job(value){job=value;},get docs(){return docs;},set docs(value){docs=value;},set remainingAfterDelete(value){remainingAfterDelete=value;},
  lookup:async uid=>{assert.equal(uid,'alice');calls.push('lookup');return user;},
  readJob:async()=>job,
  claim:async()=>{calls.push('claim');job={mode:'manual',emailHash:plan.emailHash,accountCreatedAt:'123',status:'running'};return 'lease';},
  disable:async()=>calls.push('disable'),
  inventory:async()=>{calls.push('inventory');return [...docs];},
  renew:async()=>calls.push('renew'),
  deleteBatch:async names=>{calls.push('deleteBatch');validatePaths(plan,names);if(fail==='data')throw Error('quota-exceeded');if(!remainingAfterDelete)docs=docs.filter(d=>!names.includes(d));},
  deleteAuth:async()=>{calls.push('deleteAuth');user=null;},
  complete:async()=>{calls.push('complete');if(fail==='completion')throw Error('temporary');job.status='complete';},
  failed:async()=>{calls.push('failed');job.status='retrying';}};
}
test('plans and paths cannot escape the exact project, database and user',()=>{
 for(const bad of [{...plan,project:'other'},{...plan,database:'other'},{...plan,uid:'../bob'},{...plan,uid:'alice/bob'}])assert.throws(()=>validatePlan(bad));
 for(const bad of [[rootFor(plan)+'Extra/words/a'],['projects/germanreminderapp/databases/(default)/documents/Generic/a'],[rootFor(plan),rootFor(plan)]])assert.throws(()=>validatePaths(plan,bad));
 assert.deepEqual(validatePaths(plan,[rootFor(plan)+'/words/a/nested/b']),[rootFor(plan)+'/words/a/nested/b']);
});
test('execution requires both verified request and exact UID before any RPC',async()=>{
 const service=fixture();
 for(const options of [{},{confirmedUid:'alice'},{...confirmed,confirmedUid:'bob'}])await assert.rejects(executeDeletion(plan,service,options));
 assert.deepEqual(service.calls,[]);
 assert.deepEqual(parseArgs(['--email','alice@example.test']),{email:'alice@example.test'});
 assert.throws(()=>parseArgs(['--unknown']));assert.throws(()=>parseArgs(['--execute','--execute']));
});
test('changed or recreated account is rejected before locking or deleting',async()=>{
 for(const changed of [{localId:'bob',email:'alice@example.test',createdAt:'123'},{localId:'alice',email:'bob@example.test',createdAt:'123'},{localId:'alice',email:'alice@example.test',createdAt:'999'}]){
  const service=fixture();service.user=changed;await assert.rejects(executeDeletion(plan,service,confirmed));assert(!service.calls.includes('claim'));
 }
});
test('nested documents are removed and verified before Auth, then completion is recorded',async()=>{
 const service=fixture();const result=await executeDeletion(plan,service,confirmed);
 assert.equal(result.documentsDeleted,3);assert.equal(service.docs.length,0);assert.equal(service.user,null);assert.equal(service.job.status,'complete');
 assert(service.calls.indexOf('disable')<service.calls.indexOf('deleteBatch'));
 assert(service.calls.indexOf('deleteBatch')<service.calls.indexOf('deleteAuth'));
 assert(service.calls.lastIndexOf('inventory')<service.calls.indexOf('deleteAuth'));
 assert(service.calls.indexOf('deleteAuth')<service.calls.indexOf('complete'));
});
test('quota or permission failure preserves Auth and can be resumed',async()=>{
 const service=fixture();service.fail='data';await assert.rejects(executeDeletion(plan,service,confirmed));
 assert(service.user);assert.equal(service.job.status,'retrying');assert(!service.calls.includes('deleteAuth'));
 service.fail=null;await executeDeletion(plan,service,confirmed);assert.equal(service.user,null);assert.equal(service.job.status,'complete');
});
test('post-delete verification prevents Auth deletion when documents remain',async()=>{
 const service=fixture();service.remainingAfterDelete=true;await assert.rejects(executeDeletion(plan,service,confirmed),/still-present/);assert(service.user);assert(!service.calls.includes('deleteAuth'));
});
test('failure after Auth removal resumes using the original bound deletion marker',async()=>{
 const service=fixture();service.fail='completion';await assert.rejects(executeDeletion(plan,service,confirmed));assert.equal(service.user,null);assert.equal(service.job.status,'retrying');
 service.fail=null;await executeDeletion(plan,service,confirmed);assert.equal(service.job.status,'complete');
});
test('missing Auth without a matching original marker cannot trigger deletion',async()=>{
 const service=fixture();service.user=null;service.job={mode:'manual',emailHash:emailHash('bob@example.test'),accountCreatedAt:'123'};
 await assert.rejects(executeDeletion(plan,service,confirmed));assert(!service.calls.includes('claim'));
});
test('completed jobs are idempotent after checking no user documents remain',async()=>{
 const service=fixture();await executeDeletion(plan,service,confirmed);service.calls.length=0;
 const result=await executeDeletion(plan,service,confirmed);assert.equal(result.alreadyComplete,true);assert(!service.calls.includes('claim'));assert(service.calls.includes('inventory'));
});
test('batches stay bounded at 250 writes and every batch renews the lease',async()=>{
 const service=fixture();service.docs=Array.from({length:501},(_,i)=>rootFor(plan)+'/cloudRecordsV1/doc'+i);
 await executeDeletion(plan,service,confirmed);
 assert.equal(service.calls.filter(c=>c==='deleteBatch').length,3);assert.equal(service.calls.filter(c=>c==='renew').length,4);
});
