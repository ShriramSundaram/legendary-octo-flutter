# Process a verified account deletion request

This is the owner's private operating guide for the accepted free-plan route. Requests arrive at **charmingshriram@gmail.com** and are processed on demand. No mailbox monitor or paid Functions service is deployed. Bring a verified request and its exact account identity to the assistant if you want help executing cleanup; receiving an email does not itself execute the tool.

The tool requires the existing authenticated Firebase CLI under `.local-tools/node_modules/firebase-tools`, Node 22 or 24, and administrative access to `germanreminderapp`. Billing does not need to be enabled. Firestore reads/writes/deletes still consume the free plan's quotas.

## Verify the request

1. Confirm that the person wants the **account and associated learning data** removed. Do not infer this from an unrelated support message.
2. Verify control of the registered email address. If confirmation is needed, use the registration address from Firebase Authentication, rather than an untrusted Reply-To address. Do not ask for passwords, Firebase verification codes or identity documents in the initial request.
3. Handle lost-email-access cases separately before making the verified-request assertion. A typed email address or knowledge of a UID alone is not proof of ownership.

## Preview the exact target

Run from the Flutter repository using the local Node binary:

```powershell
.local-tools/node-v24.22.3-win-x64/node.exe tools/process-account-deletion.cjs --email person@example.com
```

This is **read-only**. It looks up the account and inventories document names, including nested descendants and records whose parent document is missing. It does not download word/session payloads, disable the account or delete anything. It prints the Firebase UID, record count and private plan path. Review the UID in Firebase Authentication against the verified request.

The plan is saved only under `.local-tools/deletion-plans/UID.json`, an ignored directory. It contains the pinned project/database, UID, email hash, Auth creation time, preview count and planning time. It contains no password, access token, raw email address or vocabulary. Do not commit plans or include them in public issues.

## Execute only after confirmation

Replace UID with the **exact previewed UID**. These flags attest that identity verification happened; the script cannot read or authenticate your support inbox for you.

```powershell
.local-tools/node-v24.22.3-win-x64/node.exe tools/process-account-deletion.cjs --plan .local-tools/deletion-plans/UID.json --execute --verified-request --confirm-uid UID
```

The tool rechecks the account's email hash and Auth creation time before changing anything. A changed/recreated account, other project/database, mismatched confirmation UID or another account's document path is rejected. Existing manual jobs use a lease and optimistic Firestore preconditions to avoid simultaneous execution. An automatic-mode job is not silently overwritten.

Execution creates the server-owned deletion marker, blocks app uploads through the already-deployed rules, disables/revokes the sign-in account, re-inventories current account documents, removes them in batches of at most 250 and verifies that the tree is empty. It then removes Auth and verifies its absence before recording completion. Shared `Generic` content and other accounts are outside the permitted deletion root. No cloud photo store is used by the current app; add explicit owned-media inventory/removal before introducing cloud uploads in a future version.

This is an irreversible deletion, not a backup/export command. Once execution begins, a partial failure may leave sign-in disabled and some records removed. Auth is retained until account-data cleanup has succeeded, except when retrying a job that already removed Auth. Keep the private plan and retry the same command after a transient permission/network/quota issue is resolved. A killed operator process can leave a lease for up to 30 minutes; wait for expiration rather than overwriting an active job. New records are not uploaded while the marker exists.

## Confirm and finish maintenance

Tell the learner cleanup is complete only after the tool returns `status: complete`. Explain that the app's offline caches, device backups and optional SDK-report retention are separate. The updated app has a separately confirmed device-only removal action that cancels this account's reminders, clears its local namespace and signs it out; users can also clear app data or uninstall. Gallery originals and other accounts' local data are preserved.

After **at least 24 hours**, remove the completed marker and its private plan:

```powershell
.local-tools/node-v24.22.3-win-x64/node.exe tools/process-account-deletion.cjs --plan .local-tools/deletion-plans/UID.json --execute --verified-request --confirm-uid UID --purge-marker
```

Purging verifies the marker's identity, completion time, absence of Auth and absence of user documents. It will not remove an active/failed marker or one younger than 24 hours. No TTL service or recurring automation is enabled. Keep failed requests tracked until resolved, perform this maintenance for completed requests, and remove unnecessary support correspondence after processing/follow-up.

## Validation performed

Pure tests cover exact target checks, identity changes, missing/wrong marker handling, nested data, bounded batches, failures before/after Auth removal and idempotent retries. Real REST integration used only generated disposable accounts and verified preview, missing-parent descendants, deletion, retry after Auth removal, another account's survival and eligible marker/plan removal. The fixtures were removed; no existing users were changed and no email was sent. See `m08-operator-smoke.json`.

Physical mail-composer/browser-link and account cleanup acceptance on the phone remains a separate check. No real learner should be deleted merely to demonstrate the feature.
