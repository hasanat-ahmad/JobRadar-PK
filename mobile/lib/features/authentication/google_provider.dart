import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/config.dart';

/// Asks the project whether Google sign-in is switched on.
Future<bool> googleAvailable() async {
  const storage = FlutterSecureStorage();
  final url = await storage.read(key: 'endpoint') ?? '';
  final key = await storage.read(key: 'public') ?? '';
  if (!validConfig(url, key)) return false;
  final http = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req = await http.getUrl(Uri.parse('$url/auth/v1/settings'));
    req.followRedirects = false;
    req.headers.set('apikey', key);
    final response = await req.close().timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw const HttpException('Provider status unavailable');
    }
    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 10));
    return jsonDecode(body)['external']['google'] == true;
  } finally {
    http.close(force: true);
  }
}
