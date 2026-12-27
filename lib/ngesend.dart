/// Official zero-dependency Dart SDK for the ngesend transactional email API.
library ngesend;

export 'src/client.dart' show Ngesend, defaultBaseUrl, sdkVersion;
export 'src/exception.dart'
    show NgesendException, NgesendWebhookSignatureException;
export 'src/models.dart'
    show
        ApiKeySummary,
        CreateApiKeyRequest,
        CreateApiKeyResponse,
        CreateDomainRequest,
        CreateWebhookRequest,
        CreateWebhookResponse,
        DeleteResourceResponse,
        DomainRecord,
        EmailAttachment,
        EmailRecord,
        EmailTemplateRef,
        ListApiKeysResponse,
        ListDomainsResponse,
        ListEmailsResponse,
        ListTemplatesResponse,
        ListWebhooksResponse,
        RequestOptions,
        SendBatchEmailsResponse,
        SendEmailRequest,
        SendEmailResponse,
        TemplateRecord,
        UpdateEmailRequest,
        UpdateWebhookRequest,
        UpsertTemplateRequest,
        VerifyWebhookOptions,
        WebhookEventData,
        WebhookEventPayload,
        WebhookRecord;
export 'src/resources.dart'
    show
        ApiKeysResource,
        BatchResource,
        DomainsResource,
        EmailsResource,
        TemplatesResource,
        WebhooksResource;
export 'src/webhooks.dart'
    show Webhooks, constructWebhookEvent, verifyWebhookSignature;
