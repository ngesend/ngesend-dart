import 'package:ngesend/ngesend.dart';

Future<void> main() async {
  // Reads NGESEND_API_KEY (or fallback RESEND_API_KEY) from server environment
  final client = Ngesend();

  try {
    final email = await client.emails.send(
      SendEmailRequest(
        from: 'Acme <no-reply@acme.dev>',
        to: const <String>['customer@example.com'],
        subject: '482910 is your Acme sign-in code',
        html: '<p>Your verification code is <strong>482910</strong>.</p>',
        text: 'Your verification code is 482910.',
      ),
      options: RequestOptions.idempotency('login-otp/attempt-9f31c2'),
    );

    print('Queued email ID: ${email.id} (${email.status})');
  } on NgesendException catch (e) {
    if (e.isQuotaExhausted) {
      print('Workspace quota exhausted (402): ${e.message}');
    } else if (e.isRateLimit) {
      print('Rate limited (429), retry after: ${e.retryAfterSeconds}s');
    } else {
      rethrow;
    }
  } finally {
    client.close();
  }
}
