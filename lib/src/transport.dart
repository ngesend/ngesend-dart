import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'exception.dart';
import 'models.dart';

/// Defensive `dart:io` HTTP transport for the ngesend API.
class HttpTransporter {
  /// Maximum response body size accepted from upstream (`16 MiB`).
  static const int maxResponseBodyBytes = 16 * 1024 * 1024;

  /// Maximum byte length retained from non-JSON upstream error pages (`1 KiB`).
  static const int maxErrorMessageBytes = 1024;

  final String _apiKey;
  final String _baseUrl;
  final String _userAgent;
  final Duration _defaultTimeout;
  final Map<String, String> _defaultHeaders;
  final HttpClient _httpClient;
  final bool _ownsHttpClient;

  /// Creates an [HttpTransporter] with validated URL, API key, and default headers.
  HttpTransporter({
    required String apiKey,
    required String baseUrl,
    required String userAgent,
    Duration? timeout,
    Map<String, String>? defaultHeaders,
    HttpClient? httpClient,
  })  : _apiKey = _validateApiKey(apiKey),
        _baseUrl = validateBaseUrl(baseUrl),
        _userAgent = userAgent,
        _defaultTimeout =
            _validateTimeout(timeout) ?? const Duration(seconds: 30),
        _defaultHeaders = _sanitizeDefaultHeaders(defaultHeaders),
        _httpClient = httpClient ?? HttpClient(),
        _ownsHttpClient = httpClient == null {
    if (_ownsHttpClient) {
      _httpClient.connectionTimeout = _defaultTimeout;
    }
  }

  /// Validated base URL without trailing slash.
  String get baseUrl => _baseUrl;

  /// Closes the underlying [HttpClient] if it was created internally by this SDK.
  void close({bool force = false}) {
    if (_ownsHttpClient) {
      _httpClient.close(force: force);
    }
  }

  /// Checks whether [value] contains `\r`, `\n`, or `\x00`.
  static bool containsControlChars(String? value) {
    if (value == null) return false;
    for (var i = 0; i < value.length; i++) {
      final code = value.codeUnitAt(i);
      if (code == 0x0d || code == 0x0a || code == 0x00) {
        return true;
      }
    }
    return false;
  }

  static String _validateApiKey(String rawKey) {
    if (containsControlChars(rawKey)) {
      throw ArgumentError('API key contains invalid control characters.');
    }
    final trimmed = rawKey.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Missing ngesend API key.');
    }
    return trimmed;
  }

  static Duration? _validateTimeout(Duration? timeout) {
    if (timeout == null) return null;
    if (timeout <= Duration.zero) {
      throw ArgumentError('Timeout must be greater than zero.');
    }
    return timeout;
  }

  /// Validates and normalizes an API base URL (`http://` or `https://` without credentials, query, or fragment).
  static String validateBaseUrl(String rawUrl) {
    if (containsControlChars(rawUrl)) {
      throw ArgumentError(
        'Invalid baseUrl: must be an absolute http:// or https:// URL.',
      );
    }
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty || containsControlChars(trimmed)) {
      throw ArgumentError(
        'Invalid baseUrl: must be an absolute http:// or https:// URL.',
      );
    }
    if (trimmed.contains('?') || trimmed.contains('#')) {
      throw ArgumentError(
        'Invalid baseUrl: must not contain query parameters or fragments.',
      );
    }

    final Uri uri;
    try {
      uri = Uri.parse(trimmed);
    } on FormatException catch (e) {
      throw ArgumentError('Invalid baseUrl: ${e.message}');
    }

    final scheme = uri.scheme.toLowerCase();
    if ((scheme != 'http' && scheme != 'https') ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        trimmed.contains('@')) {
      throw ArgumentError(
        'Invalid baseUrl: must be an absolute http:// or https:// URL without credentials, query, or fragment.',
      );
    }

    var end = trimmed.length;
    while (end > 0 && trimmed.codeUnitAt(end - 1) == 0x2f /* '/' */) {
      end--;
    }
    return trimmed.substring(0, end);
  }

  /// Validates an HTTP header name/value pair against header injection.
  static void validateHeaderPair(String name, String value) {
    if (containsControlChars(name) || containsControlChars(value)) {
      throw ArgumentError('Invalid HTTP header name or value.');
    }
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('HTTP header name must not be empty.');
    }
    for (var i = 0; i < trimmedName.length; i++) {
      final c = trimmedName.codeUnitAt(i);
      if (c == 0x3a /* ':' */ ||
          c == 0x20 /* ' ' */ ||
          c == 0x09 /* '\t' */ ||
          c <= 0x1f ||
          c == 0x7f) {
        throw ArgumentError('Invalid character in HTTP header name.');
      }
    }
  }

  static Map<String, String> _sanitizeDefaultHeaders(
    Map<String, String>? headers,
  ) {
    if (headers == null || headers.isEmpty) {
      return const <String, String>{};
    }
    final out = <String, String>{};
    headers.forEach((k, v) {
      validateHeaderPair(k, v);
      final trimmedName = k.trim();
      if (trimmedName.toLowerCase() != 'authorization') {
        out[trimmedName] = v;
      }
    });
    return Map<String, String>.unmodifiable(out);
  }

  /// Validates and URL-encodes a single resource ID path segment, blocking traversal characters.
  static String encodePathSegment(String id, String label) {
    if (containsControlChars(id)) {
      throw ArgumentError('Invalid $label.');
    }
    final trimmed = id.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('$label is required.');
    }
    if (trimmed == '.' ||
        trimmed == '..' ||
        trimmed.contains('/') ||
        trimmed.contains(r'\')) {
      throw ArgumentError('Invalid $label.');
    }
    return Uri.encodeComponent(trimmed);
  }

  /// Sends a JSON request and parses the JSON object response.
  Future<Map<String, dynamic>> requestObject(
    String method,
    String path, {
    Object? body,
    RequestOptions? options,
  }) async {
    final fullUrl = '$_baseUrl${path.startsWith('/') ? path : '/$path'}';
    final effectiveTimeout =
        _validateTimeout(options?.timeout) ?? _defaultTimeout;

    final extraHeaders = <String, String>{};
    if (options?.headers != null) {
      options!.headers!.forEach((k, v) {
        validateHeaderPair(k, v);
        final trimmedName = k.trim();
        if (trimmedName.toLowerCase() != 'authorization') {
          extraHeaders[trimmedName] = v;
        }
      });
    }

    String? idempotencyKey;
    if (options?.idempotencyKey != null) {
      if (containsControlChars(options!.idempotencyKey)) {
        throw ArgumentError('Invalid Idempotency-Key header value.');
      }
      final trimmedIdem = options.idempotencyKey!.trim();
      if (trimmedIdem.isNotEmpty) {
        validateHeaderPair('Idempotency-Key', trimmedIdem);
        idempotencyKey = trimmedIdem;
      }
    }

    List<int>? encodedBody;
    if (body != null) {
      encodedBody = utf8.encode(jsonEncode(body));
    }

    HttpClientRequest? request;
    try {
      return await _executeWithTimeout(
        method: method,
        uri: Uri.parse(fullUrl),
        extraHeaders: extraHeaders,
        idempotencyKey: idempotencyKey,
        encodedBody: encodedBody,
        onRequestOpened: (req) => request = req,
      ).timeout(effectiveTimeout);
    } on TimeoutException catch (e) {
      request?.abort();
      throw NgesendException(
        errorName: 'timeout_error',
        message:
            'Request to ngesend timed out after ${effectiveTimeout.inMilliseconds}ms',
        statusCode: 0,
        cause: e,
      );
    } on NgesendException {
      rethrow;
    } on SocketException catch (e) {
      throw NgesendException(
        errorName: 'network_error',
        message: 'Network request to ngesend failed: ${e.message}',
        statusCode: 0,
        cause: e,
      );
    } on HttpException catch (e) {
      throw NgesendException(
        errorName: 'network_error',
        message: 'HTTP error communicating with ngesend: ${e.message}',
        statusCode: 0,
        cause: e,
      );
    } on HandshakeException catch (e) {
      throw NgesendException(
        errorName: 'network_error',
        message: 'TLS handshake with ngesend failed: ${e.message}',
        statusCode: 0,
        cause: e,
      );
    }
  }

  Future<Map<String, dynamic>> _executeWithTimeout({
    required String method,
    required Uri uri,
    required Map<String, String> extraHeaders,
    required String? idempotencyKey,
    required List<int>? encodedBody,
    required void Function(HttpClientRequest) onRequestOpened,
  }) async {
    final req = await _httpClient.openUrl(method, uri);
    onRequestOpened(req);

    // Prevent leaking Authorization: Bearer across HTTP redirects.
    req.followRedirects = false;
    req.maxRedirects = 0;

    req.headers.set('Accept', 'application/json');
    req.headers.set('User-Agent', _userAgent);

    _defaultHeaders.forEach(req.headers.set);
    extraHeaders.forEach(req.headers.set);

    if (idempotencyKey != null) {
      req.headers.set('Idempotency-Key', idempotencyKey);
    }

    req.headers.set('Authorization', 'Bearer $_apiKey');

    if (encodedBody != null) {
      req.headers.set('Content-Type', 'application/json');
      req.contentLength = encodedBody.length;
      req.add(encodedBody);
    }

    final res = await req.close();
    final status = res.statusCode;

    if (status >= 300 && status < 400) {
      await res.drain<void>();
      throw NgesendException(
        errorName: 'api_error',
        message:
            'Unexpected HTTP redirect ($status) blocked to protect Authorization header',
        statusCode: status,
      );
    }

    final bodyBytes = BytesBuilder(copy: false);
    var totalBytes = 0;
    await for (final chunk in res) {
      totalBytes += chunk.length;
      if (totalBytes > maxResponseBodyBytes) {
        req.abort();
        throw NgesendException(
          errorName: 'api_error',
          message:
              'Response body exceeded maximum allowed size of $maxResponseBodyBytes bytes',
          statusCode: status,
        );
      }
      bodyBytes.add(chunk);
    }

    final rawText = utf8.decode(bodyBytes.takeBytes(), allowMalformed: true);
    Object? parsed;
    if (rawText.isNotEmpty) {
      try {
        parsed = jsonDecode(rawText);
      } on FormatException {
        parsed = null;
      }
    }

    if (status < 200 || status >= 300) {
      final retryHeader = res.headers.value('retry-after')?.trim();
      final retryParsed =
          retryHeader != null ? int.tryParse(retryHeader) : null;
      final retryAfter =
          (retryParsed != null && retryParsed >= 0) ? retryParsed : null;

      var message = 'Request failed with status $status';
      if (parsed is Map && parsed['message'] is String) {
        final apiMsg = (parsed['message'] as String).trim();
        if (apiMsg.isNotEmpty) {
          message = parsed['message'] as String;
        }
      } else if (rawText.trim().isNotEmpty) {
        message = _truncateUtf8(rawText.trim(), maxErrorMessageBytes);
      }

      throw NgesendException(
        errorName: NgesendException.statusToErrorName(status),
        message: message,
        statusCode: status,
        retryAfterSeconds: retryAfter,
      );
    }

    if (parsed is Map<String, dynamic>) {
      return parsed;
    }
    if (parsed is Map) {
      return parsed.map((k, v) => MapEntry(k.toString(), v));
    }
    return <String, dynamic>{};
  }

  static String _truncateUtf8(String text, int maxBytes) {
    final bytes = utf8.encode(text);
    if (bytes.length <= maxBytes) {
      return text;
    }
    var end = maxBytes;
    while (end > 0 && (bytes[end] & 0xc0) == 0x80) {
      end--;
    }
    return '${utf8.decode(bytes.sublist(0, end))}... (truncated)';
  }
}
