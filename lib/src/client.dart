import 'dart:io';

import 'resources.dart';
import 'transport.dart';

/// Production ngesend REST API base URL.
const String defaultBaseUrl = 'https://api.ngesend.dev';

/// Current semantic version of the `ngesend` Dart SDK.
const String sdkVersion = '0.1.0';

/// Official zero-dependency Dart SDK client for the ngesend transactional email API.
///
/// Designed for server-side Dart environments (Dart Frog, Serverpod, `package:shelf`,
/// CLI tools, and backend services). Never embed live `ns_live_*` API keys inside
/// client-side Flutter mobile or web bundles.
class Ngesend {
  final HttpTransporter _transporter;

  /// Transactional email operations (`/v1/emails`).
  late final EmailsResource emails;

  /// Atomic batch email operations (`/v1/emails/batch`).
  late final BatchResource batch;

  /// Sender domain management and DNS verification (`/v1/domains`).
  late final DomainsResource domains;

  /// Workspace API key management (`/v1/api-keys`).
  late final ApiKeysResource apiKeys;

  /// Webhook endpoint management (`/v1/webhooks`) and signature verification.
  late final WebhooksResource webhooks;

  /// Reusable template management (`/v1/templates`).
  late final TemplatesResource templates;

  /// Creates an [Ngesend] client.
  ///
  /// When [apiKey] is omitted or blank, reads `NGESEND_API_KEY` from
  /// [Platform.environment], falling back to `RESEND_API_KEY`.
  Ngesend({
    String? apiKey,
    String? baseUrl,
    Duration? timeout,
    Map<String, String>? headers,
    HttpClient? httpClient,
  }) : _transporter = HttpTransporter(
          apiKey: _resolveApiKey(apiKey),
          baseUrl: _resolveBaseUrl(baseUrl),
          userAgent: 'ngesend-dart/$sdkVersion',
          timeout: timeout,
          defaultHeaders: headers,
          httpClient: httpClient,
        ) {
    emails = EmailsResource(_transporter);
    batch = BatchResource(_transporter);
    domains = DomainsResource(_transporter);
    apiKeys = ApiKeysResource(_transporter);
    webhooks = WebhooksResource(_transporter);
    templates = TemplatesResource(_transporter);
  }

  /// Closes the underlying [HttpClient] if it was created by this [Ngesend] instance.
  void close({bool force = false}) {
    _transporter.close(force: force);
  }

  static String _resolveApiKey(String? explicitKey) {
    if (HttpTransporter.containsControlChars(explicitKey)) {
      throw ArgumentError('API key contains invalid control characters.');
    }
    final trimmedExplicit = explicitKey?.trim() ?? '';
    if (trimmedExplicit.isNotEmpty) {
      return trimmedExplicit;
    }

    final ngEnv = _readEnvChecked('NGESEND_API_KEY');
    if (ngEnv != null) return ngEnv;

    final resendEnv = _readEnvChecked('RESEND_API_KEY');
    if (resendEnv != null) return resendEnv;

    throw ArgumentError(
      'Missing ngesend API key. Pass apiKey to Ngesend(apiKey: "ns_live_...") '
      'or set the NGESEND_API_KEY environment variable.',
    );
  }

  static String _resolveBaseUrl(String? explicitBaseUrl) {
    if (HttpTransporter.containsControlChars(explicitBaseUrl)) {
      throw ArgumentError('Invalid baseUrl: contains control characters.');
    }
    final trimmedExplicit = explicitBaseUrl?.trim() ?? '';
    if (trimmedExplicit.isNotEmpty) {
      return trimmedExplicit;
    }

    final envBase = _readEnvChecked('NGESEND_BASE_URL');
    if (envBase != null) return envBase;

    return defaultBaseUrl;
  }

  static String? _readEnvChecked(String name) {
    final raw = Platform.environment[name];
    if (raw == null) return null;
    if (HttpTransporter.containsControlChars(raw)) {
      throw ArgumentError(
        'Environment variable $name contains invalid control characters.',
      );
    }
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
