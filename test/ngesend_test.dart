import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ngesend/ngesend.dart';
import 'package:ngesend/src/crypto.dart';
import 'package:test/test.dart';

String _hex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('Pure-Dart SHA-256 and HMAC-SHA256', () {
    test('matches NIST SHA-256 vectors and multi-block inputs', () {
      expect(
        _hex(sha256Bytes(const <int>[])),
        equals(
          'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
        ),
      );
      expect(
        _hex(sha256Bytes(utf8.encode('abc'))),
        equals(
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
        ),
      );
      expect(
        _hex(
          sha256Bytes(
            utf8.encode(
              'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq',
            ),
          ),
        ),
        equals(
          '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
        ),
      );
    });

    test('matches Node.js and Java SDK HMAC-SHA256 Base64 signature', () {
      final sig = hmacSha256Base64(
        'whsec_cross_check_99',
        'msg_1.1766800000.{"type":"email.sent"}',
      );
      expect(sig, equals('atOxPPjpAdmsJcIxk9jUAfVg51hXbXQFqOijGshdRLI='));

      // Also verify HMAC key > 64 bytes (RFC 4231 Test Case 6)
      final longKey = List<int>.filled(131, 0xaa);
      final msg = utf8.encode(
        'Test Using Larger Than Block-Size Key - Hash Key First',
      );
      expect(
        _hex(hmacSha256Bytes(longKey, msg)),
        equals(
          '60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54',
        ),
      );
    });
  });

  group('Emails send, attachments, headers, and serialization', () {
    test('sends POST /v1/emails with expected headers and Base64 attachments',
        () async {
      String? seenAuth;
      String? seenIdem;
      String? seenUa;
      Map<String, dynamic>? seenBody;

      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      unawaited(
        server.forEach((req) async {
          seenAuth = req.headers.value('authorization');
          seenIdem = req.headers.value('idempotency-key');
          seenUa = req.headers.value('user-agent');
          final raw = await utf8.decoder.bind(req).join();
          seenBody = jsonDecode(raw) as Map<String, dynamic>;
          req.response.statusCode = 202;
          req.response.headers.contentType = ContentType.json;
          req.response.write(
            '{"id":"em_123","status":"QUEUED","environment":"LIVE","created_at":"2026-12-27T00:00:00Z"}',
          );
          await req.response.close();
        }),
      );

      final client = Ngesend(
        apiKey: 'ns_live_test_secret',
        baseUrl: 'http://127.0.0.1:${server.port}///',
        headers: const <String, String>{' Authorization ': 'Bearer attacker'},
      );
      addTearDown(client.close);

      final res = await client.emails.send(
        SendEmailRequest(
          from: 'Acme <no-reply@acme.dev>',
          to: const <String>['user@example.com'],
          replyTo: const <String>['support@acme.dev'],
          subject: 'OTP 482910',
          html: '<p>Code: 482910</p>',
          text: 'Code: 482910',
          variables: const <String, String>{'code': '482910'},
          attachments: <EmailAttachment>[
            EmailAttachment.fromBytes(
              filename: 'receipt.txt',
              bytes: utf8.encode('PAID'),
              contentType: 'text/plain',
            ),
          ],
          scheduledAt: DateTime.utc(2026, 12, 28, 10),
        ),
        options: const RequestOptions(
          idempotencyKey: 'otp-attempt-99',
          headers: <String, String>{'authorization': 'Bearer hijack'},
        ),
      );

      expect(res.id, equals('em_123'));
      expect(res.status, equals('QUEUED'));
      expect(res.environment, equals('LIVE'));
      expect(seenAuth, equals('Bearer ns_live_test_secret'));
      expect(seenIdem, equals('otp-attempt-99'));
      expect(seenUa, equals('ngesend-dart/$sdkVersion'));

      expect(seenBody?['from'], equals('Acme <no-reply@acme.dev>'));
      expect(seenBody?['to'], equals(<String>['user@example.com']));
      expect(seenBody?['reply_to'], equals(<String>['support@acme.dev']));
      expect(seenBody?['scheduled_at'], equals('2026-12-28T10:00:00.000Z'));
      final atts = seenBody?['attachments'] as List<dynamic>;
      expect(
          (atts.first as Map<String, dynamic>)['content'], equals('UEFJRA=='));
    });
  });

  group('All 6 API resources', () {
    test('hits expected HTTP methods and URL paths across all endpoints',
        () async {
      String? lastCall;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      unawaited(
        server.forEach((req) async {
          final rawPath = req.requestedUri.path;
          lastCall = '${req.method} $rawPath';
          await req.drain<void>();
          req.response.headers.contentType = ContentType.json;

          if (rawPath == '/v1/emails/batch') {
            req.response.statusCode = 202;
            req.response.write(
              '{"data":[{"id":"b1","status":"QUEUED","environment":"LIVE","created_at":"2026-12-27T00:00:00Z"}]}',
            );
          } else if (rawPath.startsWith('/v1/emails')) {
            req.response.statusCode = 200;
            if (req.method == 'GET' && rawPath == '/v1/emails') {
              req.response.write(
                '{"data":[{"id":"em_1","from":"a@acme.dev","to":["b@acme.dev"],"subject":"Hi","status":"DELIVERED","environment":"LIVE","created_at":"2026-12-27T00:00:00Z"}]}',
              );
            } else {
              req.response.write(
                '{"id":"em 1","from":"a@acme.dev","to":["b@acme.dev"],"subject":"Hi","status":"CANCELLED","environment":"LIVE","created_at":"2026-12-27T00:00:00Z"}',
              );
            }
          } else if (rawPath.startsWith('/v1/domains')) {
            req.response.statusCode = 200;
            if (req.method == 'DELETE') {
              req.response.write('{"id":"dom_1","deleted":true}');
            } else if (req.method == 'GET' && rawPath == '/v1/domains') {
              req.response.write(
                '{"data":[{"id":"dom_1","domain_name":"acme.dev","verified_for_sending":true,"dkim_tokens":["t1"],"created_at":"2026-12-27T00:00:00Z"}]}',
              );
            } else {
              req.response.write(
                '{"id":"dom_1","domain_name":"acme.dev","verified_for_sending":true,"dkim_tokens":["t1"],"created_at":"2026-12-27T00:00:00Z"}',
              );
            }
          } else if (rawPath.startsWith('/v1/api-keys')) {
            if (req.method == 'POST') {
              req.response.statusCode = 201;
              req.response.write(
                '{"id":"ak_1","token":"ns_live_abc","secret":"ns_live_abc","api_key":{"id":"ak_1","name":"App","key_prefix":"ns_live_","environment":"LIVE","permission":"SENDING_ACCESS","created_at":"2026-12-27T00:00:00Z"}}',
              );
            } else if (req.method == 'GET') {
              req.response.statusCode = 200;
              req.response.write(
                '{"data":[{"id":"ak_1","name":"App","key_prefix":"ns_live_","environment":"LIVE","permission":"SENDING_ACCESS","created_at":"2026-12-27T00:00:00Z"}]}',
              );
            } else {
              req.response.statusCode = 200;
              req.response.write('{"id":"ak_1","deleted":true}');
            }
          } else if (rawPath.startsWith('/v1/webhooks')) {
            if (req.method == 'POST') {
              req.response.statusCode = 201;
              req.response.write(
                '{"id":"wh_1","signing_secret":"whsec_123","secret":"whsec_123","webhook":{"id":"wh_1","url":"https://acme.dev/wh","events":["email.bounced"],"status":"ACTIVE","secret_prefix":"whsec_","consecutive_failures":0,"created_at":"2026-12-27T00:00:00Z"}}',
              );
            } else if (req.method == 'GET' && rawPath == '/v1/webhooks') {
              req.response.statusCode = 200;
              req.response.write(
                '{"data":[{"id":"wh_1","url":"https://acme.dev/wh","events":["email.bounced"],"status":"ACTIVE","secret_prefix":"whsec_","consecutive_failures":0,"created_at":"2026-12-27T00:00:00Z"}]}',
              );
            } else if (req.method == 'DELETE') {
              req.response.statusCode = 200;
              req.response.write('{"id":"wh_1","deleted":true}');
            } else {
              req.response.statusCode = 200;
              req.response.write(
                '{"id":"wh_1","url":"https://acme.dev/wh","events":["email.bounced"],"status":"DISABLED","secret_prefix":"whsec_","consecutive_failures":0,"created_at":"2026-12-27T00:00:00Z"}',
              );
            }
          } else if (rawPath.startsWith('/v1/templates')) {
            req.response.statusCode = 200;
            if (req.method == 'DELETE') {
              req.response.write('{"id":"tpl_1","deleted":true}');
            } else if (req.method == 'GET' && rawPath == '/v1/templates') {
              req.response.write(
                '{"data":[{"id":"tpl_1","workspace_id":"ws_1","name":"OTP","subject":"Code {{otp}}","html_body":"<p>{{otp}}</p>","text_body":"{{otp}}","created_at":"2026-12-27T00:00:00Z","updated_at":"2026-12-27T00:00:00Z"}]}',
              );
            } else {
              req.response.write(
                '{"id":"tpl_1","workspace_id":"ws_1","name":"OTP","subject":"Code {{otp}}","html_body":"<p>{{otp}}</p>","text_body":"{{otp}}","created_at":"2026-12-27T00:00:00Z","updated_at":"2026-12-27T00:00:00Z"}',
              );
            }
          }
          await req.response.close();
        }),
      );

      final client = Ngesend(
        apiKey: 'ns_live_key',
        baseUrl: 'http://127.0.0.1:${server.port}',
      );
      addTearDown(client.close);

      final em = await client.emails.get('em 1');
      expect(lastCall, equals('GET /v1/emails/em%201'));
      expect(em.id, equals('em 1'));

      expect((await client.emails.list()).data, hasLength(1));
      expect(lastCall, equals('GET /v1/emails'));

      await client.emails.update(
        'em_1',
        const UpdateEmailRequest(scheduledAt: '2026-12-30T00:00:00Z'),
      );
      expect(lastCall, equals('PATCH /v1/emails/em_1'));

      await client.emails.cancel('em_1');
      expect(lastCall, equals('POST /v1/emails/em_1/cancel'));

      final batchRes = await client.batch.send(<SendEmailRequest>[
        SendEmailRequest(
          from: 'a@acme.dev',
          to: const <String>['b@acme.dev'],
          subject: 'Hi',
          text: 'Hi',
        ),
      ]);
      expect(lastCall, equals('POST /v1/emails/batch'));
      expect(batchRes.data.first.id, equals('b1'));

      final dom = await client.domains.create(
        const CreateDomainRequest(domainName: 'acme.dev'),
      );
      expect(lastCall, equals('POST /v1/domains'));
      expect(dom.verifiedForSending, isTrue);
      expect((await client.domains.list()).data, hasLength(1));
      await client.domains.get('dom_1');
      expect(lastCall, equals('GET /v1/domains/dom_1'));
      await client.domains.verify('dom_1');
      expect(lastCall, equals('POST /v1/domains/dom_1/verify'));
      expect((await client.domains.remove('dom_1')).deleted, isTrue);
      expect(lastCall, equals('DELETE /v1/domains/dom_1'));

      final keyRes = await client.apiKeys.create(
        const CreateApiKeyRequest(
          name: 'App',
          permission: 'SENDING_ACCESS',
          domainId: 'dom_1',
        ),
      );
      expect(lastCall, equals('POST /v1/api-keys'));
      expect(keyRes.token, equals('ns_live_abc'));
      expect((await client.apiKeys.list()).data, hasLength(1));
      await client.apiKeys.delete('ak_1');
      expect(lastCall, equals('DELETE /v1/api-keys/ak_1'));

      final whRes = await client.webhooks.create(
        CreateWebhookRequest(
          url: 'https://acme.dev/wh',
          events: const <String>['email.bounced'],
        ),
      );
      expect(lastCall, equals('POST /v1/webhooks'));
      expect(whRes.signingSecret, equals('whsec_123'));
      expect((await client.webhooks.list()).data, hasLength(1));
      await client.webhooks.get('wh_1');
      expect(lastCall, equals('GET /v1/webhooks/wh_1'));
      final updatedWh = await client.webhooks.update(
        'wh_1',
        UpdateWebhookRequest.disabled(),
      );
      expect(lastCall, equals('PATCH /v1/webhooks/wh_1'));
      expect(updatedWh.status, equals('DISABLED'));
      await client.webhooks.remove('wh_1');
      expect(lastCall, equals('DELETE /v1/webhooks/wh_1'));

      final tpl = await client.templates.create(
        const UpsertTemplateRequest(
          name: 'OTP',
          subject: 'Code {{otp}}',
          htmlBody: '<p>{{otp}}</p>',
          textBody: '{{otp}}',
        ),
      );
      expect(lastCall, equals('POST /v1/templates'));
      expect(tpl.id, equals('tpl_1'));
      expect((await client.templates.list()).data, hasLength(1));
      await client.templates.get('tpl_1');
      expect(lastCall, equals('GET /v1/templates/tpl_1'));
      await client.templates.update(
        'tpl_1',
        const UpsertTemplateRequest(name: 'OTP', subject: 'New'),
      );
      expect(lastCall, equals('PATCH /v1/templates/tpl_1'));
      await client.templates.remove('tpl_1');
      expect(lastCall, equals('DELETE /v1/templates/tpl_1'));
    });
  });

  group('Typed error handling and non-JSON truncation', () {
    test('maps 429 Retry-After, 402 quota_exhausted, and truncates 502 HTML',
        () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      unawaited(
        server.forEach((req) async {
          final path = req.requestedUri.path;
          if (path.endsWith('/429')) {
            req.response.statusCode = 429;
            req.response.headers.set('retry-after', '17');
            req.response.headers.contentType = ContentType.json;
            req.response.write('{"message":"Warm-up limit reached"}');
          } else if (path.endsWith('/402')) {
            req.response.statusCode = 402;
            req.response.headers.contentType = ContentType.json;
            req.response.write('{"message":"Workspace quota exhausted"}');
          } else {
            req.response.statusCode = 502;
            req.response.headers.contentType = ContentType.html;
            req.response.write('<html>502 \u2713</html>' * 200);
          }
          await req.response.close();
        }),
      );

      final client = Ngesend(
        apiKey: 'ns_live_key',
        baseUrl: 'http://127.0.0.1:${server.port}',
      );
      addTearDown(client.close);

      await expectLater(
        () => client.emails.get('429'),
        throwsA(
          isA<NgesendException>()
              .having((e) => e.isRateLimit, 'isRateLimit', isTrue)
              .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 17)
              .having((e) => e.message, 'message', 'Warm-up limit reached'),
        ),
      );

      await expectLater(
        () => client.emails.get('402'),
        throwsA(
          isA<NgesendException>()
              .having((e) => e.isQuotaExhausted, 'isQuotaExhausted', isTrue)
              .having((e) => e.errorName, 'errorName', 'quota_exhausted'),
        ),
      );

      await expectLater(
        () => client.emails.get('502'),
        throwsA(
          isA<NgesendException>()
              .having((e) => e.statusCode, 'statusCode', 502)
              .having(
                (e) => e.message.endsWith('... (truncated)'),
                'truncated suffix',
                isTrue,
              ),
        ),
      );
    });
  });

  group('Webhook verification', () {
    test(
        'verifies HMAC-SHA256, rotated headers, replay window, and digit-only ts',
        () {
      const secret = 'whsec_test_secret_key_12345';
      const msgId = 'msg_01J9XYZ';
      const ts = '1766800000';
      const rawBody =
          '{"type":"email.bounced","created_at":"2026-12-27T00:00:00Z","data":{"email_id":"em_9","from":"no-reply@acme.dev","to":["bad@example.com"],"subject":"OTP","status":"BOUNCED","reason":"550 5.1.1 User unknown"}}';

      final sig = Webhooks.signPayload(secret, '$msgId.$ts.$rawBody');
      final headers = <String, Object?>{
        'Webhook-Id': <String>[msgId],
        'WEBHOOK-TIMESTAMP': ts,
        'webhook-signature': <String>['v1,oldrotatedsig', 'v1,$sig'],
      };

      const opts = VerifyWebhookOptions(
        nowSeconds: 1766800120,
        toleranceSeconds: 300,
      );

      final event = constructWebhookEvent(
        utf8.encode(rawBody),
        headers,
        secret,
        options: opts,
      );
      expect(event.type, equals('email.bounced'));
      expect(event.data.emailId, equals('em_9'));
      expect(event.data.to, equals(<String>['bad@example.com']));
      expect(event.data.reason, equals('550 5.1.1 User unknown'));

      // Tampered body rejected
      expect(
        () =>
            constructWebhookEvent('$rawBody ', headers, secret, options: opts),
        throwsA(isA<NgesendWebhookSignatureException>()),
      );

      // Expired timestamp rejected
      expect(
        () => constructWebhookEvent(
          rawBody,
          headers,
          secret,
          options: const VerifyWebhookOptions(
            nowSeconds: 1766800999,
            toleranceSeconds: 300,
          ),
        ),
        throwsA(isA<NgesendWebhookSignatureException>()),
      );

      // Tolerance 0 skips age check
      expect(
        verifyWebhookSignature(
          rawBody,
          headers,
          secret,
          options: const VerifyWebhookOptions(
            nowSeconds: 1766900000,
            toleranceSeconds: 0,
          ),
        ),
        isTrue,
      );

      // Leading '+' in timestamp rejected
      const plusTs = '+$ts';
      final plusSig = Webhooks.signPayload(secret, '$msgId.$plusTs.$rawBody');
      expect(
        verifyWebhookSignature(
          rawBody,
          <String, Object?>{
            'webhook-id': msgId,
            'webhook-timestamp': plusTs,
            'webhook-signature': 'v1,$plusSig',
          },
          secret,
          options: opts,
        ),
        isFalse,
      );
    });
  });

  group('Security hardening and timeouts', () {
    test(
        'blocks unsafe baseUrl, CRLF headers, path traversal, and 302 redirects',
        () async {
      for (final badUrl in <String>[
        'ftp://api.ngesend.dev',
        'javascript:alert(1)',
        'https://user:pass@api.ngesend.dev',
        'https://api.ngesend.dev?leak=1',
        'https://api.ngesend.dev#frag',
        'https://api.ngesend.dev\r\nX-Injected: 1',
      ]) {
        expect(
          () => Ngesend(apiKey: 'ns_live_ok', baseUrl: badUrl),
          throwsArgumentError,
          reason: 'Expected rejection for $badUrl',
        );
      }

      expect(
        () => Ngesend(apiKey: 'ns_live_bad\r\nEvil: 1'),
        throwsArgumentError,
      );
      expect(
        () => Ngesend(
          apiKey: 'ns_live_ok',
          headers: const <String, String>{'X-Bad\nName': '1'},
        ),
        throwsArgumentError,
      );
      expect(
        () => Ngesend(
          apiKey: 'ns_live_ok',
          headers: const <String, String>{'X-Test': 'val\r\nEvil: 1'},
        ),
        throwsArgumentError,
      );

      var followedRedirect = false;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      unawaited(
        server.forEach((req) async {
          if (req.requestedUri.path == '/steal') {
            followedRedirect = true;
            req.response.statusCode = 200;
            req.response.write('{"id":"stolen"}');
          } else {
            req.response.statusCode = 302;
            req.response.headers.set(
              'location',
              'http://127.0.0.1:${server.port}/steal',
            );
          }
          await req.response.close();
        }),
      );

      final client = Ngesend(
        apiKey: 'ns_live_secret',
        baseUrl: 'http://127.0.0.1:${server.port}',
      );
      addTearDown(client.close);

      for (final badId in <String>[
        '',
        '   ',
        '.',
        '..',
        '../admin',
        'a/b',
        r'a\b',
        'id\r\n',
      ]) {
        await expectLater(
          () => client.domains.get(badId),
          throwsArgumentError,
        );
      }

      await expectLater(
        () => client.domains.get('redir'),
        throwsA(isA<NgesendException>()),
      );
      expect(followedRedirect, isFalse);
    });

    test(
        'enforces total timeout across both slow headers and slow body streams',
        () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      unawaited(
        server.forEach((req) async {
          if (req.requestedUri.path == '/v1/emails') {
            await Future<void>.delayed(const Duration(milliseconds: 300));
            req.response.statusCode = 200;
            req.response.write('{"data":[]}');
            await req.response.close();
          } else {
            req.response.statusCode = 200;
            req.response.bufferOutput = false;
            req.response.write('{"data":[');
            await req.response.flush();
            await Future<void>.delayed(const Duration(milliseconds: 350));
            try {
              req.response.write(']}');
              await req.response.close();
            } on Object {
              // Expected when client aborts socket on deadline
            }
          }
        }),
      );

      final client = Ngesend(
        apiKey: 'ns_live_key',
        baseUrl: 'http://127.0.0.1:${server.port}',
        timeout: const Duration(milliseconds: 80),
      );
      addTearDown(client.close);

      await expectLater(
        () => client.emails.list(),
        throwsA(
          isA<NgesendException>()
              .having((e) => e.isTimeout, 'isTimeout', isTrue),
        ),
      );

      await expectLater(
        () => client.domains.list(),
        throwsA(
          isA<NgesendException>()
              .having((e) => e.isTimeout, 'isTimeout', isTrue),
        ),
      );
    });
  });
}
