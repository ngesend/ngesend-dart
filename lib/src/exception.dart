/// Exception thrown when an ngesend API request fails or encounters a transport error.
class NgesendException implements Exception {
  /// Machine-readable error category (for example `rate_limit_exceeded`, `quota_exhausted`).
  final String errorName;

  /// Human-readable error description returned by the server or transport layer.
  final String message;

  /// HTTP status code (`0` for client-side network or timeout errors).
  final int statusCode;

  /// Optional `Retry-After` delay in seconds returned on HTTP `429`.
  final int? retryAfterSeconds;

  /// Underlying exception cause when triggered by a socket or timeout failure.
  final Object? cause;

  /// Constructs an [NgesendException].
  const NgesendException({
    required this.errorName,
    required this.message,
    required this.statusCode,
    this.retryAfterSeconds,
    this.cause,
  });

  /// Whether the request hit a rate or workspace warm-up limit (`429`).
  bool get isRateLimit =>
      statusCode == 429 || errorName == 'rate_limit_exceeded';

  /// Whether the workspace has exhausted active email quota (`402`).
  bool get isQuotaExhausted =>
      statusCode == 402 || errorName == 'quota_exhausted';

  /// Whether authentication or key scope permission failed (`401` / `403`).
  bool get isAuthError =>
      statusCode == 401 ||
      statusCode == 403 ||
      errorName == 'authentication_error' ||
      errorName == 'forbidden_error';

  /// Whether the requested resource was not found (`404`).
  bool get isNotFound => statusCode == 404 || errorName == 'not_found';

  /// Whether an `Idempotency-Key` was reused with a different request payload (`409`).
  bool get isIdempotencyConflict =>
      statusCode == 409 || errorName == 'idempotency_conflict';

  /// Whether request payload or domain/recipient state failed validation (`400` / `422`).
  bool get isValidationError =>
      statusCode == 400 ||
      statusCode == 422 ||
      errorName == 'validation_error' ||
      errorName == 'unprocessable_entity';

  /// Whether the request timed out before headers or body finished arriving.
  bool get isTimeout => errorName == 'timeout_error';

  /// Whether a socket or DNS failure occurred.
  bool get isNetworkError => errorName == 'network_error';

  /// Maps an HTTP status code to the canonical ngesend error name.
  static String statusToErrorName(int status) {
    switch (status) {
      case 400:
        return 'validation_error';
      case 401:
        return 'authentication_error';
      case 402:
        return 'quota_exhausted';
      case 403:
        return 'forbidden_error';
      case 404:
        return 'not_found';
      case 409:
        return 'idempotency_conflict';
      case 422:
        return 'unprocessable_entity';
      case 429:
        return 'rate_limit_exceeded';
      default:
        return status >= 500 ? 'internal_server_error' : 'api_error';
    }
  }

  @override
  String toString() =>
      'NgesendException($errorName, status=$statusCode): $message';
}

/// Exception thrown when incoming webhook signature verification or JSON decoding fails.
class NgesendWebhookSignatureException extends NgesendException {
  /// Constructs an [NgesendWebhookSignatureException].
  const NgesendWebhookSignatureException(
    String message, {
    Object? cause,
  }) : super(
          errorName: 'webhook_signature_error',
          message: message,
          statusCode: 401,
          cause: cause,
        );

  @override
  String toString() => 'NgesendWebhookSignatureException: $message';
}
