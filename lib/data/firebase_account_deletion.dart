import 'dart:io';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'account_store.dart';
import 'account_deletion.dart';
import 'cloud_runtime.dart';
import '../reminder_runtime.dart';

// This flag enables the optional automatic Functions route. The default uses
// the free-plan verified support-email request flow.
const accountDeletionBackendReady =
    bool.fromEnvironment('ACCOUNT_DELETION_BACKEND_READY');

class FirebaseAccountDeletion implements AccountDeletionServices {
  FirebaseAccountDeletion(this.uid);
  final String uid;
  @override
  String? get currentUid => FirebaseAuth.instance.currentUser?.uid;
  void check() {
    if (currentUid != uid) throw StateError('Account changed');
  }

  @override
  Future<void> reauthenticate(String password) async {
    check();
    final user = FirebaseAuth.instance.currentUser!;
    await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password));
    check();
  }

  @override
  Future<void> cancelReminders() async {
    check();
    await ReminderRuntime.disableBeforeSignOut();
  }

  @override
  Future<void> requestServerDeletion() async {
    check();
    final response = await FirebaseFunctions.instanceFor(region: 'europe-west1')
        .httpsCallable('requestAccountDeletion')
        .call<Map<String, dynamic>>({'confirmationUid': uid});
    if (response.data['status'] != 'queued')
      throw StateError('Deletion not acknowledged');
  }

  @override
  Future<void> stopCloudSync() async {
    if (LearningCloudRuntime.uid == uid) await LearningCloudRuntime.bind(null);
  }

  @override
  Future<void> clearLocalAccount(String capturedUid) async {
    if (capturedUid != uid) throw StateError('Account mismatch');
    final box = Hive.box('LocalDatabase'),
        account = AccountStore(Hive.box('LocalDatabase'), uid);
    final prefix = account.key(''),
        preferences = await SharedPreferences.getInstance();
    final photo = preferences.getString(account.key('ImagePath'));
    final usedElsewhere = photo != null &&
        preferences.getKeys().any((key) =>
            key != account.key('ImagePath') &&
            key.endsWith(':ImagePath') &&
            preferences.getString(key) == photo);
    if (photo != null && !usedElsewhere) {
      try {
        final file = File(photo);
        if (await file.exists()) {
          final actual = await file.resolveSymbolicLinks();
          final roots = [
            await getTemporaryDirectory(),
            await getApplicationDocumentsDirectory()
          ];
          for (final root in roots) {
            final resolved = await root.resolveSymbolicLinks();
            if (actual.startsWith(resolved + Platform.pathSeparator) &&
                RegExp(r'\.(png|jpe?g|webp)$', caseSensitive: false)
                    .hasMatch(actual)) {
              await file.delete();
              break;
            }
          }
        }
      } catch (_) {} // Never erase gallery originals or another account's photo.
    }
    for (final key
        in preferences.getKeys().where((k) => k.startsWith(prefix)).toList()) {
      if (!await preferences.remove(key))
        throw StateError('Could not clear local preference');
    }
    await box.deleteAll(box.keys
        .whereType<String>()
        .where(
            (k) => k.startsWith(prefix) || k == 'emailVerificationRateV1:$uid')
        .toList());
  }

  @override
  Future<void> signOut() async {
    check();
    await FirebaseAuth.instance.signOut();
  }
}
