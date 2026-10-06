import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/auth/jwt_token_expiry.dart';

String tokenWithExpiry(int seconds) {
  final payload = base64Url.encode(utf8.encode(jsonEncode({'exp': seconds})));
  return 'header.$payload.signature';
}

void main() {
  final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);

  test('expired refresh token requires a new login', () {
    expect(isJwtExpired(tokenWithExpiry(1699999999), now: now), isTrue);
    expect(isJwtExpired(tokenWithExpiry(1700000000), now: now), isTrue);
  });

  test('valid refresh token may be renewed', () {
    expect(isJwtExpired(tokenWithExpiry(1700000001), now: now), isFalse);
  });

  test('malformed refresh token requires a new login', () {
    expect(isJwtExpired('not-a-jwt', now: now), isTrue);
    expect(isJwtExpired('header.@@@.signature', now: now), isTrue);
  });
}
