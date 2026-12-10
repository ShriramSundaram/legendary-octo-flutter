'use strict';
function recentAccount(request, now = Date.now()) {
  const uid=request.auth?.uid, issued=request.auth?.token?.auth_time;
  if(typeof uid!=='string'||! /^[A-Za-z0-9_-]{1,128}$/.test(uid))throw Object.assign(Error('authentication-required'),{code:'unauthenticated'});
  if(!Number.isInteger(issued)||now/1000-issued>300||issued>now/1000+5)throw Object.assign(Error('recent-login-required'),{code:'failed-precondition'});
  if(!request.data || Object.keys(request.data).some(key=>key!=='confirmationUid') || request.data.confirmationUid!==uid)throw Object.assign(Error('account-changed'),{code:'permission-denied'});
  return uid;
}
async function runDeletion(uid, service) {
  if(! /^[A-Za-z0-9_-]{1,128}$/.test(uid))throw Error('invalid-user');
  const lease=await service.claim(uid);
  if(lease==='complete')return 'complete';
  if(!lease)throw Error('deletion-lease-busy');
  try {
    await service.disableSessions(uid);
    await service.deleteFirestore(uid);
    await service.deleteMedia(uid);
    await service.deleteAuth(uid); // Auth is deleted only after all data cleanup.
    await service.complete(uid,lease);
    return 'complete';
  } catch(error) {
    await service.failed(uid,lease,error.code||'cleanup-failed');
    throw error; // The original Firestore event retries; no client is required.
  }
}
module.exports={recentAccount,runDeletion};
