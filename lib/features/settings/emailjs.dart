import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../state/app_state.dart';

/// Sends e-mail through EmailJS (https://www.emailjs.com). The EmailJS template
/// must use {{to_email}}, {{subject}} and {{message}}.
class EmailJs {
  static const endpoint = 'https://api.emailjs.com/api/v1.0/email/send';

  /// Throws a readable [Exception] when not configured or when EmailJS answers with a non-200 status.
  static Future<void> send(AppState app, {required String subject, required String message, String? to}) async {
    final s = app.secrets;
    if (!s.emailReady) {
      throw Exception('EmailJS is not configured (service id, template id and public key are required).');
    }
    final recipient = (to ?? app.settings.email).trim();
    if (recipient.isEmpty) {
      throw Exception('No recipient e-mail address set.');
    }
    final body = <String, dynamic>{
      'service_id': s.emailjsService.trim(),
      'template_id': s.emailjsTemplate.trim(),
      'user_id': s.emailjsPublicKey.trim(),
      if (s.emailjsPrivateKey.trim().isNotEmpty) 'accessToken': s.emailjsPrivateKey.trim(),
      'template_params': {'to_email': recipient, 'subject': subject, 'message': message},
    };
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.postUrl(Uri.parse(endpoint));
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(body)));
      final res = await req.close().timeout(const Duration(seconds: 30));
      final text = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) {
        final detail = text.trim().isEmpty ? 'no details' : text.trim();
        throw Exception('EmailJS error ${res.statusCode}: $detail');
      }
    } on SocketException catch (e) {
      throw Exception('Network error: ${e.message}');
    } on TimeoutException {
      throw Exception('EmailJS did not answer in time.');
    } finally {
      client.close(force: true);
    }
  }
}
