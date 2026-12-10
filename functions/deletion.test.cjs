const {test}=require('node:test');
const assert=require('node:assert/strict');
const {recentAccount,runDeletion}=require('./deletion.cjs');
test('only the recently authenticated caller can request deletion',()=>{
 const now=1800000000000,valid={auth:{uid:'alice',token:{auth_time:now/1000-60}},data:{confirmationUid:'alice'}};
 assert.equal(recentAccount(valid,now),'alice');
 for(const request of [{},{...valid,auth:{uid:'bob',token:{auth_time:1}}},
  {...valid,data:{uid:'bob'}},{...valid,data:{confirmationUid:'bob'}},{...valid,auth:{uid:'../bob',token:{auth_time:now/1000}}}])assert.throws(()=>recentAccount(request,now));
});
function service(failAt) {
 const calls=[];
 return {calls,claim:async()=> 'lease',
  ...Object.fromEntries(['disableSessions','deleteFirestore','deleteMedia','deleteAuth','complete','failed'].map(name=>[name,async uid=>{
   calls.push(name);assert.equal(uid,'alice');if(name===failAt)throw Object.assign(Error('temporary'),{code:'unavailable'});
  }]))};
}
test('data is deleted before Auth, then completion is recorded',async()=>{
 const s=service();assert.equal(await runDeletion('alice',s),'complete');
 assert.deepEqual(s.calls,['disableSessions','deleteFirestore','deleteMedia','deleteAuth','complete']);
});
for(const stage of ['deleteFirestore','deleteMedia'])test(`failure at ${stage} preserves Auth and retries durably`,async()=>{
 const s=service(stage);await assert.rejects(runDeletion('alice',s));
 assert(!s.calls.includes('deleteAuth'));assert.equal(s.calls.at(-1),'failed');
 s[stage]=async()=>{};assert.equal(await runDeletion('alice',s),'complete');
});
test('a completed job is idempotent and an active lease cannot run twice',async()=>{
 const s=service();s.claim=async()=> 'complete';assert.equal(await runDeletion('alice',s),'complete');assert.deepEqual(s.calls,[]);
 s.claim=async()=>null;await assert.rejects(runDeletion('alice',s));assert.deepEqual(s.calls,[]);
});
