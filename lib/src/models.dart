import 'dart:convert';

String _asString(Map<String, dynamic> map, String key) {
  final v = map[key];
  if (v == null) return '';
  return v is String ? v : v.toString();
}

String? _asNullableString(Map<String, dynamic> map, String key) {
  final v = map[key];
  if (v == null) return null;
  return v is String ? v : v.toString();
}

bool _asBool(Map<String, dynamic> map, String key) {
  final v = map[key];
  return v is bool ? v : false;
}

int _asInt(Map<String, dynamic> map, String key) {
  final v = map[key];
  if (v is num) return v.toInt();
  return 0;
}

int? _asNullableInt(Map<String, dynamic> map, String key) {
  final v = map[key];
  if (v is num) return v.toInt();
  return null;
}

List<String> _asStringList(Map<String, dynamic> map, String key) {
  final v = map[key];
  if (v is List) {
    return List<String>.unmodifiable(
      v.where((e) => e != null).map((e) => e.toString()),
    );
  }
  return const <String>[];
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  return const <String, dynamic>{};
}

List<Object?> _asList(Object? value) {
  if (value is List) return value;
  return const <Object?>[];
}

/// Per-request options such as `Idempotency-Key`, extra headers, or timeout override.
class RequestOptions {
  /// Optional `Idempotency-Key` header value (retained for 24 hours on mutating endpoints).
  final String? idempotencyKey;

  /// Optional extra HTTP headers sent on this request.
  final Map<String, String>? headers;

  /// Optional per-request timeout override.
  final Duration? timeout;

  /// Creates [RequestOptions].
  const RequestOptions({
    this.idempotencyKey,
    this.headers,
    this.timeout,
  });

  /// Convenience factory for passing only an `Idempotency-Key`.
  factory RequestOptions.idempotency(String key) =>
      RequestOptions(idempotencyKey: key);
}

/// Email attachment input (up to 5 files, 5 MB total decoded).
class EmailAttachment {
  /// Attachment file name shown in mail clients (for example `invoice.pdf`).
  final String filename;

  /// Base64-encoded file bytes.
  final String content;

  /// Optional MIME content type (for example `application/pdf`).
  final String? contentType;

  const EmailAttachment._({
    required this.filename,
    required this.content,
    this.contentType,
  });

  /// Creates an attachment by Base64-encoding raw binary [bytes].
  factory EmailAttachment.fromBytes({
    required String filename,
    required List<int> bytes,
    String? contentType,
  }) =>
      EmailAttachment._(
        filename: filename,
        content: base64Encode(bytes),
        contentType: contentType,
      );

  /// Creates an attachment from an already Base64-encoded [content] string.
  factory EmailAttachment.fromBase64({
    required String filename,
    required String content,
    String? contentType,
  }) =>
      EmailAttachment._(
        filename: filename,
        content: content,
        contentType: contentType,
      );

  /// Serializes this attachment to the ngesend REST JSON payload shape.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'filename': filename,
        'content': content,
        if (contentType != null && contentType!.isNotEmpty)
          'content_type': contentType,
      };
}

/// Nested template reference option for [SendEmailRequest].
class EmailTemplateRef {
  /// Stored template UUID.
  final String id;

  /// Optional template variable substitutions.
  final Map<String, String>? variables;

  /// Creates an [EmailTemplateRef].
  const EmailTemplateRef({
    required this.id,
    this.variables,
  });

  /// Serializes to JSON map.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        if (variables != null && variables!.isNotEmpty) 'variables': variables,
      };
}

/// Request payload for sending an email via `POST /v1/emails` or `POST /v1/emails/batch`.
class SendEmailRequest {
  /// Sender address using a verified domain (for example `Acme <no-reply@acme.dev>`).
  final String from;

  /// Primary recipient email address(es).
  final List<String> to;

  /// Optional CC recipient(s).
  final List<String>? cc;

  /// Optional BCC recipient(s).
  final List<String>? bcc;

  /// Optional Reply-To address(es).
  final List<String>? replyTo;

  /// Email subject line (optional when sending via stored template).
  final String? subject;

  /// HTML email body.
  final String? html;

  /// Plain-text email body fallback.
  final String? text;

  /// Stored template UUID.
  final String? templateId;

  /// Template placeholder variables (`{{key}}`).
  final Map<String, String>? variables;

  /// Nested template reference alternative to [templateId].
  final EmailTemplateRef? template;

  /// Optional file attachments.
  final List<EmailAttachment>? attachments;

  /// Optional future scheduled delivery timestamp (`DateTime`, converted to UTC ISO-8601).
  final DateTime? scheduledAt;

  /// Optional pre-formatted RFC3339 `scheduled_at` timestamp string.
  final String? scheduledAtRaw;

  /// Creates a [SendEmailRequest].
  SendEmailRequest({
    required this.from,
    required List<String> to,
    this.cc,
    this.bcc,
    this.replyTo,
    this.subject,
    this.html,
    this.text,
    this.templateId,
    this.variables,
    this.template,
    this.attachments,
    this.scheduledAt,
    this.scheduledAtRaw,
  }) : to = List<String>.unmodifiable(to) {
    if (this.to.isEmpty) {
      throw ArgumentError(
          'SendEmailRequest.to must contain at least one recipient.');
    }
  }

  /// Serializes this request to the ngesend REST JSON payload shape.
  Map<String, dynamic> toJson() {
    final resolvedSchedule =
        scheduledAtRaw ?? scheduledAt?.toUtc().toIso8601String();
    return <String, dynamic>{
      'from': from,
      'to': to,
      if (cc != null) 'cc': cc,
      if (bcc != null) 'bcc': bcc,
      if (replyTo != null) 'reply_to': replyTo,
      if (subject != null) 'subject': subject,
      if (html != null) 'html': html,
      if (text != null) 'text': text,
      if (templateId != null) 'template_id': templateId,
      if (variables != null) 'variables': variables,
      if (template != null) 'template': template!.toJson(),
      if (attachments != null)
        'attachments': attachments!.map((a) => a.toJson()).toList(),
      if (resolvedSchedule != null) 'scheduled_at': resolvedSchedule,
    };
  }
}

/// Response returned when an email is queued via `POST /v1/emails`.
class SendEmailResponse {
  /// Unique email ID (`em_...`).
  final String id;

  /// Initial delivery state (`QUEUED` or `SCHEDULED`).
  final String status;

  /// Key environment (`LIVE` or `TEST`).
  final String environment;

  /// RFC3339 scheduled delivery time if scheduled.
  final String? scheduledAt;

  /// RFC3339 creation timestamp.
  final String createdAt;

  /// Raw response map.
  final Map<String, dynamic> raw;

  /// Parses a [SendEmailResponse] from JSON.
  SendEmailResponse.fromJson(Map<String, dynamic> json)
      : raw = Map<String, dynamic>.unmodifiable(json),
        id = _asString(json, 'id'),
        status = _asString(json, 'status'),
        environment = _asString(json, 'environment'),
        scheduledAt = _asNullableString(json, 'scheduled_at'),
        createdAt = _asString(json, 'created_at');
}

/// Response returned by `POST /v1/emails/batch`.
class SendBatchEmailsResponse {
  /// Queued email items in batch order.
  final List<SendEmailResponse> data;

  /// Parses a [SendBatchEmailsResponse] from JSON.
  SendBatchEmailsResponse.fromJson(Map<String, dynamic> json)
      : data = List<SendEmailResponse>.unmodifiable(
          _asList(json['data'])
              .map((item) => SendEmailResponse.fromJson(_asMap(item))),
        );
}

/// Detailed email record returned by `GET`, `PATCH`, `cancel`, and `list`.
class EmailRecord {
  /// Unique email ID.
  final String id;

  /// Sender address.
  final String from;

  /// Recipient addresses.
  final List<String> to;

  /// Email subject line.
  final String subject;

  /// Delivery status (`QUEUED`, `SCHEDULED`, `SENT`, `DELIVERED`, `BOUNCED`, `COMPLAINED`, `FAILED`, `CANCELLED`).
  final String status;

  /// Workspace environment (`LIVE` or `TEST`).
  final String environment;

  /// Downstream SES message ID when dispatched.
  final String? sesMessageId;

  /// HTML body if retained (null under zero-body logging).
  final String? htmlBody;

  /// Last delivery error message if failed.
  final String? lastError;

  /// Scheduled delivery timestamp if scheduled.
  final String? scheduledAt;

  /// Sent timestamp if sent.
  final String? sentAt;

  /// Delivered timestamp if delivered.
  final String? deliveredAt;

  /// Creation timestamp.
  final String createdAt;

  /// Raw response map.
  final Map<String, dynamic> raw;

  /// Parses an [EmailRecord] from JSON.
  EmailRecord.fromJson(Map<String, dynamic> json)
      : raw = Map<String, dynamic>.unmodifiable(json),
        id = _asString(json, 'id'),
        from = _asString(json, 'from'),
        to = _asStringList(json, 'to'),
        subject = _asString(json, 'subject'),
        status = _asString(json, 'status'),
        environment = _asString(json, 'environment'),
        sesMessageId = _asNullableString(json, 'ses_message_id'),
        htmlBody = _asNullableString(json, 'html_body'),
        lastError = _asNullableString(json, 'last_error'),
        scheduledAt = _asNullableString(json, 'scheduled_at'),
        sentAt = _asNullableString(json, 'sent_at'),
        deliveredAt = _asNullableString(json, 'delivered_at'),
        createdAt = _asString(json, 'created_at');
}

/// Response returned by `GET /v1/emails`.
class ListEmailsResponse {
  /// Recent workspace email records.
  final List<EmailRecord> data;

  /// Parses a [ListEmailsResponse] from JSON.
  ListEmailsResponse.fromJson(Map<String, dynamic> json)
      : data = List<EmailRecord>.unmodifiable(
          _asList(json['data'])
              .map((item) => EmailRecord.fromJson(_asMap(item))),
        );
}

/// Request payload for rescheduling a scheduled email (`PATCH /v1/emails/{id}`).
class UpdateEmailRequest {
  /// New future delivery timestamp in RFC3339 format.
  final String scheduledAt;

  /// Creates an [UpdateEmailRequest] from a [DateTime] (converted to UTC ISO-8601).
  UpdateEmailRequest.fromDateTime(DateTime dateTime)
      : scheduledAt = dateTime.toUtc().toIso8601String();

  /// Creates an [UpdateEmailRequest] from an RFC3339 string.
  const UpdateEmailRequest({required this.scheduledAt});

  /// Serializes to JSON map.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'scheduled_at': scheduledAt,
      };
}

/// Request payload for registering a sender domain (`POST /v1/domains`).
class CreateDomainRequest {
  /// Sender domain name (for example `acme.dev` or `mail.acme.dev`).
  final String domainName;

  /// Optional AWS region identifier.
  final String? region;

  /// Creates a [CreateDomainRequest].
  const CreateDomainRequest({
    required this.domainName,
    this.region,
  });

  /// Serializes to JSON map.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'domain_name': domainName,
        if (region != null && region!.isNotEmpty) 'region': region,
      };
}

/// Sender domain record and DNS verification metadata.
class DomainRecord {
  /// Domain UUID.
  final String id;

  /// Registered domain name.
  final String domainName;

  /// Delivery region.
  final String region;

  /// Custom `MAIL FROM` subdomain (typically `send`).
  final String mailFromSubdomain;

  /// DKIM selector (typically `ngesend`).
  final String dkimSelector;

  /// DKIM public key TXT value.
  final String dkimPublicKey;

  /// DKIM CNAME tokens.
  final List<String> dkimTokens;

  /// DKIM verification status.
  final String dkimStatus;

  /// Custom `MAIL FROM` verification status.
  final String mailFromStatus;

  /// Whether this domain is verified and ready for live sending.
  final bool verifiedForSending;

  /// Creation timestamp.
  final String createdAt;

  /// Raw response map.
  final Map<String, dynamic> raw;

  /// Parses a [DomainRecord] from JSON.
  DomainRecord.fromJson(Map<String, dynamic> json)
      : raw = Map<String, dynamic>.unmodifiable(json),
        id = _asString(json, 'id'),
        domainName = _asString(json, 'domain_name'),
        region = _asString(json, 'region'),
        mailFromSubdomain = _asString(json, 'mail_from_subdomain'),
        dkimSelector = _asString(json, 'dkim_selector'),
        dkimPublicKey = _asString(json, 'dkim_public_key'),
        dkimTokens = _asStringList(json, 'dkim_tokens'),
        dkimStatus = _asString(json, 'dkim_status'),
        mailFromStatus = _asString(json, 'mail_from_status'),
        verifiedForSending = _asBool(json, 'verified_for_sending'),
        createdAt = _asString(json, 'created_at');
}

/// Response returned by `GET /v1/domains`.
class ListDomainsResponse {
  /// Registered domains in the workspace.
  final List<DomainRecord> data;

  /// Parses a [ListDomainsResponse] from JSON.
  ListDomainsResponse.fromJson(Map<String, dynamic> json)
      : data = List<DomainRecord>.unmodifiable(
          _asList(json['data'])
              .map((item) => DomainRecord.fromJson(_asMap(item))),
        );
}

/// Deletion confirmation returned by `DELETE` endpoints.
class DeleteResourceResponse {
  /// Deleted resource ID.
  final String id;

  /// Whether deletion succeeded.
  final bool deleted;

  /// Parses a [DeleteResourceResponse] from JSON.
  DeleteResourceResponse.fromJson(Map<String, dynamic> json)
      : id = _asString(json, 'id'),
        deleted = _asBool(json, 'deleted');
}

/// Request payload for creating an API key (`POST /v1/api-keys`).
class CreateApiKeyRequest {
  /// Descriptive key label.
  final String name;

  /// Permission scope (`SENDING_ACCESS` or `FULL_ACCESS`).
  final String? permission;

  /// Environment (`LIVE` or `TEST`).
  final String? environment;

  /// Optional domain UUID restriction.
  final String? domainId;

  /// Optional quota pack UUID restriction.
  final String? quotaId;

  /// Creates a [CreateApiKeyRequest].
  const CreateApiKeyRequest({
    required this.name,
    this.permission,
    this.environment,
    this.domainId,
    this.quotaId,
  });

  /// Serializes to JSON map.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        if (permission != null && permission!.isNotEmpty)
          'permission': permission,
        if (environment != null && environment!.isNotEmpty)
          'environment': environment,
        if (domainId != null && domainId!.isNotEmpty) 'domain_id': domainId,
        if (quotaId != null && quotaId!.isNotEmpty) 'quota_id': quotaId,
      };
}

/// Non-secret metadata for an active workspace API key.
class ApiKeySummary {
  /// API key UUID.
  final String id;

  /// Key display name.
  final String name;

  /// Public key prefix (for example `ns_live_`).
  final String keyPrefix;

  /// Key environment (`LIVE` or `TEST`).
  final String environment;

  /// Key permission (`SENDING_ACCESS` or `FULL_ACCESS`).
  final String permission;

  /// Scoped domain ID if restricted.
  final String? domainId;

  /// Scoped domain name if restricted.
  final String? domainName;

  /// Scoped quota ID if restricted.
  final String? quotaId;

  /// Scoped quota name if restricted.
  final String? quotaName;

  /// Creation timestamp.
  final String createdAt;

  /// Last usage timestamp if ever used.
  final String? lastUsedAt;

  /// Raw response map.
  final Map<String, dynamic> raw;

  /// Parses an [ApiKeySummary] from JSON.
  ApiKeySummary.fromJson(Map<String, dynamic> json)
      : raw = Map<String, dynamic>.unmodifiable(json),
        id = _asString(json, 'id'),
        name = _asString(json, 'name'),
        keyPrefix = _asString(json, 'key_prefix'),
        environment = _asString(json, 'environment'),
        permission = _asString(json, 'permission'),
        domainId = _asNullableString(json, 'domain_id'),
        domainName = _asNullableString(json, 'domain_name'),
        quotaId = _asNullableString(json, 'quota_id'),
        quotaName = _asNullableString(json, 'quota_name'),
        createdAt = _asString(json, 'created_at'),
        lastUsedAt = _asNullableString(json, 'last_used_at');
}

/// Response returned when creating an API key (`POST /v1/api-keys`).
class CreateApiKeyResponse {
  /// API key UUID.
  final String id;

  /// Full secret Bearer token (returned only once at creation time).
  final String token;

  /// Alias of [token].
  final String secret;

  /// Summary metadata for the created key.
  final ApiKeySummary apiKey;

  /// Parses a [CreateApiKeyResponse] from JSON.
  CreateApiKeyResponse.fromJson(Map<String, dynamic> json)
      : id = _asString(json, 'id'),
        token = _asString(json, 'token'),
        secret = _asString(json, 'secret'),
        apiKey = ApiKeySummary.fromJson(_asMap(json['api_key']));
}

/// Response returned by `GET /v1/api-keys`.
class ListApiKeysResponse {
  /// Active workspace API keys.
  final List<ApiKeySummary> data;

  /// Parses a [ListApiKeysResponse] from JSON.
  ListApiKeysResponse.fromJson(Map<String, dynamic> json)
      : data = List<ApiKeySummary>.unmodifiable(
          _asList(json['data'])
              .map((item) => ApiKeySummary.fromJson(_asMap(item))),
        );
}

/// Request payload for registering a webhook endpoint (`POST /v1/webhooks`).
class CreateWebhookRequest {
  /// HTTPS destination URL.
  final String url;

  /// Subscribed event types (for example `email.delivered`, `email.bounced`).
  final List<String> events;

  /// Creates a [CreateWebhookRequest].
  CreateWebhookRequest({
    required this.url,
    required List<String> events,
  }) : events = List<String>.unmodifiable(events);

  /// Serializes to JSON map.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'url': url,
        'events': events,
      };
}

/// Registered webhook endpoint record.
class WebhookRecord {
  /// Webhook UUID.
  final String id;

  /// Endpoint URL.
  final String url;

  /// Subscribed event names.
  final List<String> events;

  /// Endpoint status (`ACTIVE` or `DISABLED`).
  final String status;

  /// Signing secret prefix (`whsec_...`).
  final String secretPrefix;

  /// Count of consecutive delivery failures.
  final int consecutiveFailures;

  /// Creation timestamp.
  final String createdAt;

  /// Raw response map.
  final Map<String, dynamic> raw;

  /// Parses a [WebhookRecord] from JSON.
  WebhookRecord.fromJson(Map<String, dynamic> json)
      : raw = Map<String, dynamic>.unmodifiable(json),
        id = _asString(json, 'id'),
        url = _asString(json, 'url'),
        events = _asStringList(json, 'events'),
        status = _asString(json, 'status'),
        secretPrefix = _asString(json, 'secret_prefix'),
        consecutiveFailures = _asInt(json, 'consecutive_failures'),
        createdAt = _asString(json, 'created_at');
}

/// Response returned when creating a webhook endpoint (`POST /v1/webhooks`).
class CreateWebhookResponse {
  /// Webhook UUID.
  final String id;

  /// Full `whsec_...` signing secret (returned only once at creation time).
  final String signingSecret;

  /// Alias of [signingSecret].
  final String secret;

  /// Created webhook metadata.
  final WebhookRecord webhook;

  /// Parses a [CreateWebhookResponse] from JSON.
  CreateWebhookResponse.fromJson(Map<String, dynamic> json)
      : id = _asString(json, 'id'),
        signingSecret = _asString(json, 'signing_secret'),
        secret = _asString(json, 'secret'),
        webhook = WebhookRecord.fromJson(_asMap(json['webhook']));
}

/// Response returned by `GET /v1/webhooks`.
class ListWebhooksResponse {
  /// Registered webhook endpoints.
  final List<WebhookRecord> data;

  /// Parses a [ListWebhooksResponse] from JSON.
  ListWebhooksResponse.fromJson(Map<String, dynamic> json)
      : data = List<WebhookRecord>.unmodifiable(
          _asList(json['data'])
              .map((item) => WebhookRecord.fromJson(_asMap(item))),
        );
}

/// Request payload for enabling or disabling a webhook (`PATCH /v1/webhooks/{id}`).
class UpdateWebhookRequest {
  /// Target status (`ACTIVE` or `DISABLED`).
  final String status;

  /// Creates an [UpdateWebhookRequest].
  const UpdateWebhookRequest({required this.status});

  /// Convenience factory for `ACTIVE`.
  factory UpdateWebhookRequest.active() =>
      const UpdateWebhookRequest(status: 'ACTIVE');

  /// Convenience factory for `DISABLED`.
  factory UpdateWebhookRequest.disabled() =>
      const UpdateWebhookRequest(status: 'DISABLED');

  /// Serializes to JSON map.
  Map<String, dynamic> toJson() => <String, dynamic>{'status': status};
}

/// Request payload for creating or updating a template (`POST /v1/templates` or `PATCH /v1/templates/{id}`).
class UpsertTemplateRequest {
  /// Template display name.
  final String name;

  /// Subject template string.
  final String subject;

  /// HTML body template with `{{variable}}` placeholders.
  final String htmlBody;

  /// Plain-text body template with `{{variable}}` placeholders.
  final String textBody;

  /// Creates an [UpsertTemplateRequest].
  const UpsertTemplateRequest({
    required this.name,
    required this.subject,
    this.htmlBody = '',
    this.textBody = '',
  });

  /// Serializes to JSON map.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'subject': subject,
        'html_body': htmlBody,
        'text_body': textBody,
      };
}

/// Reusable template record.
class TemplateRecord {
  /// Template UUID.
  final String id;

  /// Owning workspace UUID.
  final String workspaceId;

  /// Template name.
  final String name;

  /// Subject template.
  final String subject;

  /// HTML template body.
  final String htmlBody;

  /// Plain-text template body.
  final String textBody;

  /// Creation timestamp.
  final String createdAt;

  /// Last update timestamp.
  final String updatedAt;

  /// Raw response map.
  final Map<String, dynamic> raw;

  /// Parses a [TemplateRecord] from JSON.
  TemplateRecord.fromJson(Map<String, dynamic> json)
      : raw = Map<String, dynamic>.unmodifiable(json),
        id = _asString(json, 'id'),
        workspaceId = _asString(json, 'workspace_id'),
        name = _asString(json, 'name'),
        subject = _asString(json, 'subject'),
        htmlBody = _asString(json, 'html_body'),
        textBody = _asString(json, 'text_body'),
        createdAt = _asString(json, 'created_at'),
        updatedAt = _asString(json, 'updated_at');
}

/// Response returned by `GET /v1/templates`.
class ListTemplatesResponse {
  /// Workspace templates.
  final List<TemplateRecord> data;

  /// Parses a [ListTemplatesResponse] from JSON.
  ListTemplatesResponse.fromJson(Map<String, dynamic> json)
      : data = List<TemplateRecord>.unmodifiable(
          _asList(json['data'])
              .map((item) => TemplateRecord.fromJson(_asMap(item))),
        );
}

/// Options for verifying incoming ngesend webhook signatures.
class VerifyWebhookOptions {
  /// Default maximum allowed clock skew in seconds (5 minutes).
  static const int defaultToleranceSeconds = 300;

  /// Maximum allowed difference between `webhook-timestamp` and current time in seconds (`0` disables age check).
  final int toleranceSeconds;

  /// Optional current Unix epoch timestamp override in seconds (primarily for deterministic unit tests).
  final int? nowSeconds;

  /// Creates [VerifyWebhookOptions].
  const VerifyWebhookOptions({
    this.toleranceSeconds = defaultToleranceSeconds,
    this.nowSeconds,
  }) : assert(toleranceSeconds >= 0, 'toleranceSeconds must be >= 0');
}

/// Event data nested inside [WebhookEventPayload].
class WebhookEventData {
  /// Email ID associated with the delivery event.
  final String emailId;

  /// Sender address.
  final String from;

  /// Recipient addresses.
  final List<String> to;

  /// Email subject line.
  final String subject;

  /// Updated delivery status.
  final String status;

  /// Optional workspace reputation health score.
  final int? healthScore;

  /// Optional bounce/failure diagnostic reason.
  final String? reason;

  /// Raw event data map.
  final Map<String, dynamic> raw;

  /// Parses [WebhookEventData] from JSON.
  WebhookEventData.fromJson(Map<String, dynamic> json)
      : raw = Map<String, dynamic>.unmodifiable(json),
        emailId = _asString(json, 'email_id'),
        from = _asString(json, 'from'),
        to = _asStringList(json, 'to'),
        subject = _asString(json, 'subject'),
        status = _asString(json, 'status'),
        healthScore = _asNullableInt(json, 'health_score'),
        reason = _asNullableString(json, 'reason');
}

/// Verified and parsed ngesend webhook event payload.
class WebhookEventPayload {
  /// Event name (`email.sent`, `email.delivered`, `email.bounced`, `email.complained`, `email.failed`).
  final String type;

  /// RFC3339 event creation timestamp.
  final String createdAt;

  /// Delivery event details.
  final WebhookEventData data;

  /// Raw parsed JSON object.
  final Map<String, dynamic> raw;

  /// Parses a [WebhookEventPayload] from JSON.
  WebhookEventPayload.fromJson(Map<String, dynamic> json)
      : raw = Map<String, dynamic>.unmodifiable(json),
        type = _asString(json, 'type'),
        createdAt = _asString(json, 'created_at'),
        data = WebhookEventData.fromJson(_asMap(json['data']));
}
