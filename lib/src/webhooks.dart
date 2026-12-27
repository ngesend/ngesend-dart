import 'dart:convert';

import 'crypto.dart';
import 'exception.dart';
import 'models.dart';

bool _isAsciiDigits(String value) {
  if (value.isEmpty) return false;
  for (var i = 0; i < value.length; i++) {
    final c = value.codeUnitAt(i);
    if (c < 0x30 || c > 0x39) {
      return false;
    }
  }
  return true;
}

String? _readHeaderTrimmed(Map<String, Object?> headers, String targetName) {
  final lower = targetName.toLowerCase();
  for (final entry in headers.entries) {
    if (entry.key.toLowerCase() == lower) {
      final val = entry.value;
      if (val == null) return null;
      if (val is String) {
        final t = val.trim();
        return t.isEmpty ? null : t;
      }
      if (val is Iterable) {
        for (final item in val) {
          if (item != null) {
            final t = item.toString().trim();
            return t.isEmpty ? null : t;
          }
          break;
        }
        return null;
      }
      final t = val.toString().trim();
      return t.isEmpty ? null : t;
    }
  }
  return null;
}

String? _readHeaderJoined(Map<String, Object?> headers, String targetName) {
  final lower = targetName.toLowerCase();
  final parts = <String>[];
  for (final entry in headers.entries) {
    if (entry.key.toLowerCase() != lower) continue;
    final val = entry.value;
    if (val == null) continue;
    if (val is Iterable) {
      for (final item in val) {
        if (item != null) {
          final t = item.toString().trim();
          if (t.isNotEmpty) parts.add(t);
        }
      }
    } else {
      final t = val.toString().trim();
      if (t.isNotEmpty) parts.add(t);
    }
  }
  return parts.isEmpty ? null : parts.join(' ');
}

String _normalizeRawBody(Object rawBody) {
  if (rawBody is String) {
    return rawBody;
  }
  if (rawBody is List<int>) {
    return utf8.decode(rawBody);
  }
  throw ArgumentError(
    'rawBody must be a String or List<int> (Uint8List), got ${rawBody.runtimeType}.',
  );
}

/// Verifies an incoming ngesend webhook `HMAC-SHA256` signature in constant time
/// across `{webhook-id}.{webhook-timestamp}.{rawBody}` with a 5-minute replay window by default.
bool verifyWebhookSignature(
  Object rawBody,
  Map<String, Object?> headers,
  String secret, {
  VerifyWebhookOptions? options,
}) {
  final trimmedSecret = secret.trim();
  if (trimmedSecret.isEmpty) {
    return false;
  }

  final tolerance =
      options?.toleranceSeconds ?? VerifyWebhookOptions.defaultToleranceSeconds;
  if (tolerance < 0) {
    throw ArgumentError('toleranceSeconds must be >= 0.');
  }

  final msgId = _readHeaderTrimmed(headers, 'webhook-id');
  final tsRaw = _readHeaderTrimmed(headers, 'webhook-timestamp');
  final sigHeader = _readHeaderJoined(headers, 'webhook-signature');

  if (msgId == null || tsRaw == null || sigHeader == null) {
    return false;
  }

  if (!_isAsciiDigits(tsRaw)) {
    return false;
  }

  final ts = int.tryParse(tsRaw);
  if (ts == null || ts <= 0) {
    return false;
  }

  if (tolerance > 0) {
    final nowSeconds =
        options?.nowSeconds ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    if ((nowSeconds - ts).abs() > tolerance) {
      return false;
    }
  }

  final String bodyStr;
  try {
    bodyStr = _normalizeRawBody(rawBody);
  } on FormatException {
    return false;
  }

  final computed = hmacSha256Base64(trimmedSecret, '$msgId.$tsRaw.$bodyStr');
  final tokens = sigHeader.split(RegExp(r'\s+'));
  var matched = false;
  for (final token in tokens) {
    if (!token.startsWith('v1,')) {
      continue;
    }
    final candidate = token.substring(3);
    if (candidate.isNotEmpty && timingSafeEqualStrings(computed, candidate)) {
      matched = true;
    }
  }
  return matched;
}

/// Verifies the webhook signature and parses [rawBody] into a typed [WebhookEventPayload].
///
/// Throws [NgesendWebhookSignatureException] if signature verification fails or JSON is invalid.
WebhookEventPayload constructWebhookEvent(
  Object rawBody,
  Map<String, Object?> headers,
  String secret, {
  VerifyWebhookOptions? options,
}) {
  if (!verifyWebhookSignature(rawBody, headers, secret, options: options)) {
    throw const NgesendWebhookSignatureException(
      'Invalid or expired ngesend webhook signature',
    );
  }

  final bodyStr = _normalizeRawBody(rawBody);
  try {
    final decoded = jsonDecode(bodyStr);
    if (decoded is Map<String, dynamic>) {
      return WebhookEventPayload.fromJson(decoded);
    }
    if (decoded is Map) {
      return WebhookEventPayload.fromJson(
        decoded.map((k, v) => MapEntry(k.toString(), v)),
      );
    }
    throw const NgesendWebhookSignatureException(
      'Verified webhook payload is not a JSON object',
    );
  } on FormatException catch (e) {
    throw NgesendWebhookSignatureException(
      'Invalid JSON body in verified ngesend webhook payload',
      cause: e,
    );
  }
}

/// Static utility namespace for webhook signature verification.
abstract final class Webhooks {
  /// Verifies an incoming webhook signature in constant time.
  static bool verifySignature(
    Object rawBody,
    Map<String, Object?> headers,
    String secret, {
    VerifyWebhookOptions? options,
  }) =>
      verifyWebhookSignature(rawBody, headers, secret, options: options);

  /// Verifies signature and parses the event payload, or throws [NgesendWebhookSignatureException].
  static WebhookEventPayload constructEvent(
    Object rawBody,
    Map<String, Object?> headers,
    String secret, {
    VerifyWebhookOptions? options,
  }) =>
      constructWebhookEvent(rawBody, headers, secret, options: options);

  /// Computes Base64-encoded HMAC-SHA256 for `{id}.{timestamp}.{rawBody}` testing and verification.
  static String signPayload(String secret, String signedContent) =>
      hmacSha256Base64(secret, signedContent);
}
