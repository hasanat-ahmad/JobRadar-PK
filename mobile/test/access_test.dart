import 'package:flutter_test/flutter_test.dart';

import 'package:jobradar/features/authentication/auth_links.dart';

void main() {
  test('only the exact app callback with one PKCE code is accepted', () {
    const code = 'abcdefghij0123456789';
    expect(callbackCode(Uri.parse('$authCallback?code=$code')), code);
    for (final bad in [
      'https://auth/callback?code=$code',
      'pk.jobradar.jobradar://other/callback?code=$code',
      '$authCallback/bad?code=$code',
      '$authCallback?code=$code&code=second',
      '$authCallback?code=$code#access_token=unsafe',
      '$authCallback?code=x',
    ]) {
      expect(callbackCode(Uri.parse(bad)), isNull);
    }
  });
}
