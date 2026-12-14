import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mesh_utility/src/services/app_notice.dart';
import 'package:mesh_utility/src/services/worker_api.dart';

void main() {
  group('parseAppNotice', () {
    test('accepts a numeric min_version', () {
      final notice = parseAppNotice({
        'min_version': 30,
        'message': 'Please update.',
        'url': 'https://example.com/r',
      });
      expect(notice, isNotNull);
      expect(notice!.minAlpha, 30);
      expect(notice.message, 'Please update.');
      expect(notice.url, 'https://example.com/r');
    });

    test('accepts Alpha-30 and a long version string', () {
      final alpha = parseAppNotice({
        'min_version': 'Alpha-30',
        'message': 'm',
        'url': 'u',
      });
      final long = parseAppNotice({
        'min_version': '1.0.0-alpha.30+34',
        'message': '',
        'url': '',
      });
      final plain = parseAppNotice({
        'min_version': '30',
        'message': 'm',
        'url': 'u',
      });
      expect(alpha?.minAlpha, 30);
      expect(long?.minAlpha, 30);
      expect(plain?.minAlpha, 30);
      expect(long?.message, '');
      expect(long?.url, '');
    });

    test('rejects garbage and missing fields', () {
      expect(parseAppNotice(null), isNull);
      expect(parseAppNotice(<Object?>[]), isNull);
      expect(
        parseAppNotice({'min_version': 'nope', 'message': 'm', 'url': 'u'}),
        isNull,
      );
      expect(
        parseAppNotice({'min_version': 30.5, 'message': 'm', 'url': 'u'}),
        isNull,
      );
      expect(
        parseAppNotice({'min_version': -1, 'message': 'm', 'url': 'u'}),
        isNull,
      );
      expect(parseAppNotice({'message': 'm', 'url': 'u'}), isNull);
      expect(parseAppNotice({'min_version': 30, 'url': 'u'}), isNull);
      expect(parseAppNotice({'min_version': 30, 'message': 'm'}), isNull);
      expect(
        parseAppNotice({'min_version': 30, 'message': 1, 'url': 'u'}),
        isNull,
      );
    });
  });

  group('appNeedsUpdate', () {
    const notice = AppNotice(
      minAlpha: 30,
      message: 'Update',
      url: 'https://example.com',
    );

    test('is true only when the current alpha is lower', () {
      expect(appNeedsUpdate('Alpha-29', notice), isTrue);
      expect(appNeedsUpdate('1.0.0-alpha.29+33', notice), isTrue);
      expect(appNeedsUpdate('Alpha-30', notice), isFalse);
      expect(appNeedsUpdate('1.0.0-alpha.30+34', notice), isFalse);
      expect(appNeedsUpdate('Alpha-31', notice), isFalse);
    });

    test('is false for a null notice or an unparsable current version', () {
      expect(appNeedsUpdate('Alpha-1', null), isFalse);
      expect(appNeedsUpdate('nope', notice), isFalse);
      expect(appNeedsUpdate('', notice), isFalse);
    });
  });

  group('WorkerApi.fetchNotice', () {
    Future<http.Response> jsonResponse(Object? body, {int status = 200}) {
      return Future<http.Response>.value(
        http.Response(
          body is String ? body : jsonEncode(body),
          status,
          headers: const {'content-type': 'application/json'},
        ),
      );
    }

    test('parses a 200 JSON notice', () async {
      Uri? seen;
      final api = WorkerApi(
        'https://worker.example',
        httpGet: (uri) async {
          seen = uri;
          return jsonResponse({
            'min_version': 'Alpha-30',
            'message': 'Please update.',
            'url': 'https://example.com/r',
          });
        },
      );

      final notice = await api.fetchNotice();
      expect(seen?.path, '/notice');
      expect(notice?.minAlpha, 30);
      expect(notice?.message, 'Please update.');
      expect(notice?.url, 'https://example.com/r');
    });

    test('uses the fallback host when the primary request fails', () async {
      final api = WorkerApi(
        'https://primary.example',
        fallbackBaseUrl: 'https://fallback.example',
        httpGet: (uri) async {
          if (uri.host == 'primary.example') throw Exception('down');
          return jsonResponse({
            'min_version': 40,
            'message': 'Update',
            'url': 'https://example.com',
          });
        },
      );

      final notice = await api.fetchNotice();
      expect(notice?.minAlpha, 40);
    });

    test(
      'returns null on 404, thrown errors, bad JSON, and wrong type',
      () async {
        final missing = WorkerApi(
          'https://worker.example',
          httpGet: (uri) => jsonResponse({'error': 'nope'}, status: 404),
        );
        final thrown = WorkerApi(
          'https://worker.example',
          httpGet: (uri) async => throw StateError('offline'),
        );
        final badJson = WorkerApi(
          'https://worker.example',
          httpGet: (uri) => jsonResponse('not-json'),
        );
        final wrongType = WorkerApi(
          'https://worker.example',
          httpGet: (uri) async {
            return http.Response(
              jsonEncode({'min_version': 30, 'message': 'm', 'url': 'u'}),
              200,
              headers: const {'content-type': 'text/html'},
            );
          },
        );

        expect(await missing.fetchNotice(), isNull);
        expect(await thrown.fetchNotice(), isNull);
        expect(await badJson.fetchNotice(), isNull);
        expect(await wrongType.fetchNotice(), isNull);
      },
    );
  });
}
