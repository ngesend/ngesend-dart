## 1.0.0

- First stable release for the ngesend REST API v1 contract (all tests passing, no breaking changes).

## 0.1.0

- Initial release of the official zero-dependency `ngesend` Dart SDK.
- Full coverage of `/v1/emails`, `/v1/emails/batch`, `/v1/domains`, `/v1/api-keys`, `/v1/webhooks`, and `/v1/templates`.
- Built-in constant-time `HMAC-SHA256` webhook signature verification (`constructWebhookEvent` and `verifyWebhookSignature`).
- Defensive HTTP transport (`followRedirects = false`, CRLF/path-traversal protection, 16 MiB body cap, and total request+body deadline).
