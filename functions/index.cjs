'use strict';
const {initializeApp}=require('firebase-admin/app');
const {getAuth}=require('firebase-admin/auth');
const {getFirestore,Timestamp}=require('firebase-admin/firestore');
const {getStorage}=require('firebase-admin/storage');
const {onCall,HttpsError}=require('firebase-functions/v2/https');
const {onDocumentCreated}=require('firebase-functions/v2/firestore');
const {randomUUID}=require('node:crypto');
const {recentAccount,runDeletion}=require('./deletion.cjs');
initializeApp();
const db=getFirestore(),auth=getAuth();
const job=uid=>db.collection('accountDeletionJobsV1').doc(uid);
const options={region:'europe-west1',maxInstances:1,minInstances:0,concurrency:1,memory:'256MiB'};
exports.requestAccountDeletion=onCall({...options,enforceAppCheck:true},async request=>{
  let uid;
  try{uid=recentAccount(request);}catch(e){throw new HttpsError(e.code,e.message);}
  await db.runTransaction(async transaction=>{
    const ref=job(uid),before=await transaction.get(ref);
    if(!before.exists)transaction.create(ref,{schemaVersion:1,status:'queued',requestedAt:Timestamp.now()});
  });
  return {status:'queued'};
});
exports.processAccountDeletion=onDocumentCreated({...options,timeoutSeconds:540,retry:true,
  document:'accountDeletionJobsV1/{uid}'},async event=>{
  // Manual Spark-plan jobs are executed by the authenticated operator tool.
  if(event.data?.data()?.mode==='manual')return;
  const uid=event.params.uid;
  await runDeletion(uid,{
    claim:async()=>db.runTransaction(async transaction=>{
      const ref=job(uid),snapshot=await transaction.get(ref),data=snapshot.data();
      if(!data)throw Error('missing-deletion-job');
      if(data.status==='complete')return 'complete';
      if(data.leaseUntil?.toMillis()>Date.now())return null;
      const lease=randomUUID();
      transaction.update(ref,{status:'running',lease,leaseUntil:Timestamp.fromMillis(Date.now()+600000)});
      return lease;
    }),
    disableSessions:async()=>{
      try{await auth.updateUser(uid,{disabled:true});await auth.revokeRefreshTokens(uid);}
      catch(e){if(e.code!=='auth/user-not-found')throw e;}
    },
    deleteFirestore:async()=>db.recursiveDelete(db.collection('User').doc(uid)),
    deleteMedia:async()=>{
      // Current profile photos are device-only. Configure this only if private
      // Storage media is introduced; restrict cleanup to this user's prefixes.
      if(!process.env.USER_MEDIA_BUCKET)return;
      const bucket=getStorage().bucket(process.env.USER_MEDIA_BUCKET);
      for(const prefix of [`users/${uid}/`,`profiles/${uid}/`])await bucket.deleteFiles({prefix});
    },
    deleteAuth:async()=>{try{await auth.deleteUser(uid);}catch(e){if(e.code!=='auth/user-not-found')throw e;}},
    complete:async(_,lease)=>db.runTransaction(async transaction=>{
      const ref=job(uid),snapshot=await transaction.get(ref);
      if(snapshot.data()?.lease!==lease)throw Error('deletion-lease-changed');
      transaction.set(ref,{schemaVersion:1,status:'complete',completedAt:Timestamp.now(),
        expiresAt:Timestamp.fromMillis(Date.now()+86400000)});
    }),
    failed:async(_,lease,code)=>db.runTransaction(async transaction=>{
      const ref=job(uid),snapshot=await transaction.get(ref);
      if(snapshot.data()?.lease===lease)transaction.update(ref,{status:'retrying',leaseUntil:Timestamp.fromMillis(0),
        errorCode:String(code).replace(/[^a-zA-Z0-9_/-]/g,'').slice(0,80)});
    }),
  });
});
