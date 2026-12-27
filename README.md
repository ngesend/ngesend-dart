# ngesend Dart SDK

Official zero-dependency Dart SDK for the [ngesend](https://ngesend.dev) transactional email API (`https://api.ngesend.dev`).

- **Zero runtime dependencies:** Built purely on `dart:io` and `dart:convert` with a built-in SHA-256 / `HMAC-SHA256` engine, so it never conflicts with `http` or `crypto` versions in your `pubspec.yaml`.
- **Made for Dart backends & CLI:** Works out of the box with **Dart Frog**, **Serverpod**, **`package:shelf`**, and Dart CLI scripts (`^3.0.0`).
- **Full API coverage:** Emails, Batch, Domains, API Keys, Templates, Webhooks, and constant-time `HMAC-SHA256` webhook signature verification.

> **Security note for Flutter developers:** Never bundle a live `ns_live_*` API key inside a client-side Flutter Android, iOS, desktop, or web app. Anyone can extract secrets from client binaries and abuse your sending domain. Always call your own backend API from Flutter, and send transactional emails from your backend using `package:ngesend` (or any official ngesend server SDK).

## Installation

```bash
dart pub add ngesend
```

## Quick Start

Set `NGESEND_API_KEY` in your server environment (falls back to `RESEND_API_KEY` automatically):

```dart
import 'package:ngesend/ngesend.dart';

Future<void> main() async {
  final client = Ngesend(); // reads NGESEND_API_KEY

  try {
    final email = await client.emails.send(
      SendEmailRequest(
        from: 'Acme <no-reply@acme.dev>',
        to: const ['customer@example.com'],
        subject: '482910 is your Acme sign-in code',
        html: '<p>Your verification code is <strong>482910</strong>.</p>',
        text: 'Your verification code is 482910.',
      ),
      options: RequestOptions.idempotency('login-otp/attempt-9f31c2'),
    );

    print('Queued email ID: ${email.id}');
  } on NgesendException catch (e) {
    if (e.isQuotaExhausted) {
      print('Workspace quota empty (402): ${e.message}');
    } else if (e.isRateLimit) {
      print('Rate limited (429), retry after: ${e.retryAfterSeconds}s');
    } else {
      rethrow;
    }
  } finally {
    client.close();
  }
}
```

## Verifying Webhooks (`package:shelf` / Dart Frog)

Always pass the **exact raw request body** (`String` or `Uint8List`) before JSON decoding to `constructWebhookEvent`:

```dart
import 'package:ngesend/ngesend.dart';
import 'package:shelf/shelf.dart';

Future<Response> handleNgesendWebhook(Request request, String webhookSecret) async {
  final rawBody = await request.readAsString();

  try {
    final event = constructWebhookEvent(
      rawBody,
      request.headersAll,
      webhookSecret,
    );

    if (event.type == 'email.bounced' || event.type == 'email.complained') {
      // Suppress event.data.to in your database
    }

    return Response.ok('{"received":true}', headers: {'content-type': 'application/json'});
  } on NgesendWebhookSignatureException {
    return Response.unauthorized('{"error":"invalid signature"}');
  }
}
```

## Running Tests

```bash
dart analyze --fatal-infos
dart test
```

## License

MIT
