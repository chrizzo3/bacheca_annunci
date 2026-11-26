import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../models/azienda.dart';

class AuthTokenPayload {
  final int aziendaId;
  final String email;
  final String nome;

  const AuthTokenPayload({
    required this.aziendaId,
    required this.email,
    required this.nome,
  });
}

class AuthService {
  static final Random _random = Random.secure();
  static const int _hashIterations = 10000;
  static const Duration _tokenTtl = Duration(days: 30);

  final List<int> _jwtSecretBytes;

  AuthService(String secretBase64)
      : _jwtSecretBytes = base64Url.decode(_padBase64(secretBase64));

  static String generateRandomToken([int byteLength = 32]) {
    final bytes = Uint8List(byteLength);
    for (var i = 0; i < byteLength; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  static String generateSalt() => generateRandomToken(16);

  static String hashPassword(String password, String salt) {
    final saltBytes = utf8.encode(salt);
    final passwordBytes = utf8.encode(password);
    var digest = Hmac(sha256, passwordBytes).convert(saltBytes).bytes;

    for (var i = 1; i < _hashIterations; i++) {
      digest = Hmac(sha256, passwordBytes).convert(digest).bytes;
    }

    return base64UrlEncode(digest).replaceAll('=', '');
  }

  static bool verifyPassword(
    String password,
    String salt,
    String expectedHash,
  ) {
    final actualHash = hashPassword(password, salt);
    return constantTimeEquals(actualHash, expectedHash);
  }

  String createToken(AziendaRecord azienda) {
    final nowSeconds = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    final expSeconds =
        DateTime.now().toUtc().add(_tokenTtl).millisecondsSinceEpoch ~/ 1000;

    final header = _encodeJsonBase64Url({'alg': 'HS256', 'typ': 'JWT'});
    final payload = _encodeJsonBase64Url({
      'sub': azienda.id,
      'email': azienda.email,
      'nome': azienda.nome,
      'iat': nowSeconds,
      'exp': expSeconds,
    });

    final signingInput = '$header.$payload';
    final signatureBytes =
        Hmac(sha256, _jwtSecretBytes).convert(utf8.encode(signingInput)).bytes;
    final signature = base64UrlEncode(signatureBytes).replaceAll('=', '');

    return '$signingInput.$signature';
  }

  AuthTokenPayload? verifyToken(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;

    final header = parts[0];
    final payload = parts[1];
    final signature = parts[2];

    final signingInput = '$header.$payload';
    final expectedSigBytes =
        Hmac(sha256, _jwtSecretBytes).convert(utf8.encode(signingInput)).bytes;
    final expectedSig = base64UrlEncode(expectedSigBytes).replaceAll('=', '');

    if (!constantTimeEquals(signature, expectedSig)) {
      return null;
    }

    try {
      final payloadJson = jsonDecode(
        utf8.decode(base64Url.decode(_padBase64(payload))),
      );
      if (payloadJson is! Map<String, dynamic>) return null;

      final exp = payloadJson['exp'];
      final nowSeconds = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      if (exp is! int || exp < nowSeconds) return null;

      final sub = payloadJson['sub'];
      final email = payloadJson['email'];
      final nome = payloadJson['nome'];
      if (sub is! int || email is! String || nome is! String) return null;

      return AuthTokenPayload(
        aziendaId: sub,
        email: email,
        nome: nome,
      );
    } catch (_) {
      return null;
    }
  }

  static bool constantTimeEquals(String a, String b) {
    final aBytes = utf8.encode(a);
    final bBytes = utf8.encode(b);
    if (aBytes.length != bBytes.length) return false;
    var diff = 0;
    for (var i = 0; i < aBytes.length; i++) {
      diff |= aBytes[i] ^ bBytes[i];
    }
    return diff == 0;
  }

  static String _encodeJsonBase64Url(Map<String, dynamic> map) {
    return base64UrlEncode(utf8.encode(jsonEncode(map))).replaceAll('=', '');
  }

  static String _padBase64(String input) {
    final mod = input.length % 4;
    if (mod == 0) return input;
    return input.padRight(input.length + (4 - mod), '=');
  }
}
