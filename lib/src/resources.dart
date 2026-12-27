import 'models.dart';
import 'transport.dart';
import 'webhooks.dart';

/// Transactional email operations (`/v1/emails`).
class EmailsResource {
  final HttpTransporter _transport;

  /// Creates an [EmailsResource].
  const EmailsResource(this._transport);

  /// Queues a transactional email (`POST /v1/emails`).
  Future<SendEmailResponse> send(
    SendEmailRequest request, {
    RequestOptions? options,
  }) async {
    final json = await _transport.requestObject(
      'POST',
      '/v1/emails',
      body: request.toJson(),
      options: options,
    );
    return SendEmailResponse.fromJson(json);
  }

  /// Retrieves a single email by ID (`GET /v1/emails/{id}`). Requires `FULL_ACCESS`.
  Future<EmailRecord> get(
    String id, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Email ID');
    final json = await _transport.requestObject(
      'GET',
      '/v1/emails/$safeId',
      options: options,
    );
    return EmailRecord.fromJson(json);
  }

  /// Lists recent emails in the workspace (`GET /v1/emails`). Requires `FULL_ACCESS`.
  Future<ListEmailsResponse> list({RequestOptions? options}) async {
    final json = await _transport.requestObject(
      'GET',
      '/v1/emails',
      options: options,
    );
    return ListEmailsResponse.fromJson(json);
  }

  /// Reschedules a scheduled email (`PATCH /v1/emails/{id}`). Requires `FULL_ACCESS`.
  Future<EmailRecord> update(
    String id,
    UpdateEmailRequest request, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Email ID');
    final json = await _transport.requestObject(
      'PATCH',
      '/v1/emails/$safeId',
      body: request.toJson(),
      options: options,
    );
    return EmailRecord.fromJson(json);
  }

  /// Cancels a scheduled email before dispatch (`POST /v1/emails/{id}/cancel`). Requires `FULL_ACCESS`.
  Future<EmailRecord> cancel(
    String id, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Email ID');
    final json = await _transport.requestObject(
      'POST',
      '/v1/emails/$safeId/cancel',
      options: options,
    );
    return EmailRecord.fromJson(json);
  }
}

/// Atomic batch email operations (`POST /v1/emails/batch`).
class BatchResource {
  final HttpTransporter _transport;

  /// Creates a [BatchResource].
  const BatchResource(this._transport);

  /// Queues up to 100 distinct emails atomically in a single HTTP request.
  Future<SendBatchEmailsResponse> send(
    List<SendEmailRequest> emails, {
    RequestOptions? options,
  }) async {
    final json = await _transport.requestObject(
      'POST',
      '/v1/emails/batch',
      body: <String, dynamic>{
        'emails': emails.map((e) => e.toJson()).toList(),
      },
      options: options,
    );
    return SendBatchEmailsResponse.fromJson(json);
  }
}

/// Sender domain management and DNS verification (`/v1/domains`).
class DomainsResource {
  final HttpTransporter _transport;

  /// Creates a [DomainsResource].
  const DomainsResource(this._transport);

  /// Registers a sender domain (`POST /v1/domains`). Requires `FULL_ACCESS`.
  Future<DomainRecord> create(
    CreateDomainRequest request, {
    RequestOptions? options,
  }) async {
    final json = await _transport.requestObject(
      'POST',
      '/v1/domains',
      body: request.toJson(),
      options: options,
    );
    return DomainRecord.fromJson(json);
  }

  /// Lists workspace domains (`GET /v1/domains`). Requires `FULL_ACCESS`.
  Future<ListDomainsResponse> list({RequestOptions? options}) async {
    final json = await _transport.requestObject(
      'GET',
      '/v1/domains',
      options: options,
    );
    return ListDomainsResponse.fromJson(json);
  }

  /// Retrieves domain details and DNS verification status (`GET /v1/domains/{id}`). Requires `FULL_ACCESS`.
  Future<DomainRecord> get(
    String id, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Domain ID');
    final json = await _transport.requestObject(
      'GET',
      '/v1/domains/$safeId',
      options: options,
    );
    return DomainRecord.fromJson(json);
  }

  /// Triggers live DNS verification for a domain (`POST /v1/domains/{id}/verify`). Requires `FULL_ACCESS`.
  Future<DomainRecord> verify(
    String id, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Domain ID');
    final json = await _transport.requestObject(
      'POST',
      '/v1/domains/$safeId/verify',
      options: options,
    );
    return DomainRecord.fromJson(json);
  }

  /// Deletes a domain from the workspace (`DELETE /v1/domains/{id}`). Requires `FULL_ACCESS`.
  Future<DeleteResourceResponse> remove(
    String id, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Domain ID');
    final json = await _transport.requestObject(
      'DELETE',
      '/v1/domains/$safeId',
      options: options,
    );
    return DeleteResourceResponse.fromJson(json);
  }

  /// Alias for [remove].
  Future<DeleteResourceResponse> delete(
    String id, {
    RequestOptions? options,
  }) =>
      remove(id, options: options);
}

/// Workspace API key management (`/v1/api-keys`).
class ApiKeysResource {
  final HttpTransporter _transport;

  /// Creates an [ApiKeysResource].
  const ApiKeysResource(this._transport);

  /// Creates a new API key (`POST /v1/api-keys`). Requires `FULL_ACCESS`.
  Future<CreateApiKeyResponse> create(
    CreateApiKeyRequest request, {
    RequestOptions? options,
  }) async {
    final json = await _transport.requestObject(
      'POST',
      '/v1/api-keys',
      body: request.toJson(),
      options: options,
    );
    return CreateApiKeyResponse.fromJson(json);
  }

  /// Lists active API keys (`GET /v1/api-keys`). Requires `FULL_ACCESS`.
  Future<ListApiKeysResponse> list({RequestOptions? options}) async {
    final json = await _transport.requestObject(
      'GET',
      '/v1/api-keys',
      options: options,
    );
    return ListApiKeysResponse.fromJson(json);
  }

  /// Revokes an API key (`DELETE /v1/api-keys/{id}`). Requires `FULL_ACCESS`.
  Future<DeleteResourceResponse> remove(
    String id, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'API key ID');
    final json = await _transport.requestObject(
      'DELETE',
      '/v1/api-keys/$safeId',
      options: options,
    );
    return DeleteResourceResponse.fromJson(json);
  }

  /// Alias for [remove].
  Future<DeleteResourceResponse> delete(
    String id, {
    RequestOptions? options,
  }) =>
      remove(id, options: options);
}

/// Webhook endpoint management (`/v1/webhooks`) and incoming signature verification.
class WebhooksResource {
  final HttpTransporter _transport;

  /// Creates a [WebhooksResource].
  const WebhooksResource(this._transport);

  /// Registers a webhook endpoint (`POST /v1/webhooks`). Requires `FULL_ACCESS`.
  Future<CreateWebhookResponse> create(
    CreateWebhookRequest request, {
    RequestOptions? options,
  }) async {
    final json = await _transport.requestObject(
      'POST',
      '/v1/webhooks',
      body: request.toJson(),
      options: options,
    );
    return CreateWebhookResponse.fromJson(json);
  }

  /// Lists registered webhooks (`GET /v1/webhooks`). Requires `FULL_ACCESS`.
  Future<ListWebhooksResponse> list({RequestOptions? options}) async {
    final json = await _transport.requestObject(
      'GET',
      '/v1/webhooks',
      options: options,
    );
    return ListWebhooksResponse.fromJson(json);
  }

  /// Retrieves a webhook by ID (`GET /v1/webhooks/{id}`). Requires `FULL_ACCESS`.
  Future<WebhookRecord> get(
    String id, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Webhook ID');
    final json = await _transport.requestObject(
      'GET',
      '/v1/webhooks/$safeId',
      options: options,
    );
    return WebhookRecord.fromJson(json);
  }

  /// Enables or disables a webhook (`PATCH /v1/webhooks/{id}`). Requires `FULL_ACCESS`.
  Future<WebhookRecord> update(
    String id,
    UpdateWebhookRequest request, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Webhook ID');
    final json = await _transport.requestObject(
      'PATCH',
      '/v1/webhooks/$safeId',
      body: request.toJson(),
      options: options,
    );
    return WebhookRecord.fromJson(json);
  }

  /// Deletes a webhook (`DELETE /v1/webhooks/{id}`). Requires `FULL_ACCESS`.
  Future<DeleteResourceResponse> remove(
    String id, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Webhook ID');
    final json = await _transport.requestObject(
      'DELETE',
      '/v1/webhooks/$safeId',
      options: options,
    );
    return DeleteResourceResponse.fromJson(json);
  }

  /// Alias for [remove].
  Future<DeleteResourceResponse> delete(
    String id, {
    RequestOptions? options,
  }) =>
      remove(id, options: options);

  /// Verifies an incoming webhook `HMAC-SHA256` signature in constant time.
  bool verify(
    Object rawBody,
    Map<String, Object?> headers,
    String secret, {
    VerifyWebhookOptions? options,
  }) =>
      verifyWebhookSignature(rawBody, headers, secret, options: options);

  /// Verifies signature and parses [rawBody] into a typed [WebhookEventPayload].
  WebhookEventPayload constructEvent(
    Object rawBody,
    Map<String, Object?> headers,
    String secret, {
    VerifyWebhookOptions? options,
  }) =>
      constructWebhookEvent(rawBody, headers, secret, options: options);
}

/// Reusable template management (`/v1/templates`).
class TemplatesResource {
  final HttpTransporter _transport;

  /// Creates a [TemplatesResource].
  const TemplatesResource(this._transport);

  /// Creates a reusable template (`POST /v1/templates`). Requires `FULL_ACCESS`.
  Future<TemplateRecord> create(
    UpsertTemplateRequest request, {
    RequestOptions? options,
  }) async {
    final json = await _transport.requestObject(
      'POST',
      '/v1/templates',
      body: request.toJson(),
      options: options,
    );
    return TemplateRecord.fromJson(json);
  }

  /// Lists templates in the workspace (`GET /v1/templates`). Requires `FULL_ACCESS`.
  Future<ListTemplatesResponse> list({RequestOptions? options}) async {
    final json = await _transport.requestObject(
      'GET',
      '/v1/templates',
      options: options,
    );
    return ListTemplatesResponse.fromJson(json);
  }

  /// Retrieves a template by ID (`GET /v1/templates/{id}`). Requires `FULL_ACCESS`.
  Future<TemplateRecord> get(
    String id, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Template ID');
    final json = await _transport.requestObject(
      'GET',
      '/v1/templates/$safeId',
      options: options,
    );
    return TemplateRecord.fromJson(json);
  }

  /// Updates an existing template (`PATCH /v1/templates/{id}`). Requires `FULL_ACCESS`.
  Future<TemplateRecord> update(
    String id,
    UpsertTemplateRequest request, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Template ID');
    final json = await _transport.requestObject(
      'PATCH',
      '/v1/templates/$safeId',
      body: request.toJson(),
      options: options,
    );
    return TemplateRecord.fromJson(json);
  }

  /// Deletes a template (`DELETE /v1/templates/{id}`). Requires `FULL_ACCESS`.
  Future<DeleteResourceResponse> remove(
    String id, {
    RequestOptions? options,
  }) async {
    final safeId = HttpTransporter.encodePathSegment(id, 'Template ID');
    final json = await _transport.requestObject(
      'DELETE',
      '/v1/templates/$safeId',
      options: options,
    );
    return DeleteResourceResponse.fromJson(json);
  }

  /// Alias for [remove].
  Future<DeleteResourceResponse> delete(
    String id, {
    RequestOptions? options,
  }) =>
      remove(id, options: options);
}
