import 'package:flutter/services.dart';

const supportEmail = 'charmingshriram@gmail.com';
const privacyPolicyUrl =
    'https://github.com/ShriramSundaram/germanreminder/blob/main/privacy-policy.md';
const deletionHelpUrl =
    'https://github.com/ShriramSundaram/germanreminder/blob/main/delete-account.md';

String deletionRequestBody(String accountEmail) {
  final email = accountEmail.trim();
  final safeEmail = email.length <= 254 &&
      !email.contains(RegExp(r'[\r\n]')) &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
  return 'Please delete my German Reminder account and associated learning data.\n\n'
      'Registered account email: ${safeEmail ? email : "[enter your registered email]"}\n\n'
      'I understand that this request will be verified before removal. '
      'Please confirm when the account and associated data have been deleted.\n\n'
      'I will not include my password, verification codes or payment details.';
}

abstract class SupportLinks {
  Future<bool> composeDeletionEmail(String body);
  Future<bool> openPrivacyPolicy();
  Future<bool> openDeletionHelp();
}

class PlatformSupportLinks implements SupportLinks {
  const PlatformSupportLinks();
  static const _channel = MethodChannel('german_reminder/support');
  Future<bool> _open(String method, [Map<String, dynamic>? arguments]) async {
    try {
      return await _channel.invokeMethod<bool>(method, arguments) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> composeDeletionEmail(String body) =>
      _open('composeDeletionEmail', {'body': body});
  @override
  Future<bool> openPrivacyPolicy() => _open('openPrivacyPolicy');
  @override
  Future<bool> openDeletionHelp() => _open('openDeletionHelp');
}
