import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_utility/src/services/settings_store.dart';

void main() {
  const next = 'https://api.mesh-utility.org';

  group('SettingsStore.migrateLegacyWorkerUrl', () {
    test('rewrites every legacy mesh-utility.org/api variant', () {
      expect(
        SettingsStore.migrateLegacyWorkerUrl(
          'https://mesh-utility.org/api',
          next,
        ),
        next,
      );
      expect(
        SettingsStore.migrateLegacyWorkerUrl(
          'http://mesh-utility.org/api',
          next,
        ),
        next,
      );
      expect(
        SettingsStore.migrateLegacyWorkerUrl(
          'https://www.mesh-utility.org/api',
          next,
        ),
        next,
      );
      expect(
        SettingsStore.migrateLegacyWorkerUrl(
          'http://www.mesh-utility.org/api',
          next,
        ),
        next,
      );
    });

    test('rewrites trim, case, and trailing slashes', () {
      expect(
        SettingsStore.migrateLegacyWorkerUrl(
          '  HTTPS://Mesh-Utility.org/API/  ',
          next,
        ),
        next,
      );
      expect(
        SettingsStore.migrateLegacyWorkerUrl(
          'https://www.mesh-utility.org/api///',
          next,
        ),
        next,
      );
      expect(
        SettingsStore.migrateLegacyWorkerUrl(
          'https://mesh-utility.org/api',
          'https://custom.example/api',
        ),
        'https://custom.example/api',
      );
    });

    test('leaves workers.dev and custom urls unchanged', () {
      const workers = 'https://mesh-utility-worker.aaffiliate796.workers.dev';
      expect(SettingsStore.migrateLegacyWorkerUrl(workers, next), workers);
      expect(
        SettingsStore.migrateLegacyWorkerUrl('$workers/', next),
        '$workers/',
      );

      const custom = 'https://example.com/api';
      expect(SettingsStore.migrateLegacyWorkerUrl(custom, next), custom);

      const otherPath = 'https://mesh-utility.org/api/extra';
      expect(SettingsStore.migrateLegacyWorkerUrl(otherPath, next), otherPath);

      const apex = 'https://mesh-utility.org';
      expect(SettingsStore.migrateLegacyWorkerUrl(apex, next), apex);

      const already = 'https://api.mesh-utility.org';
      expect(SettingsStore.migrateLegacyWorkerUrl(already, next), already);

      const spaced = '  https://example.com/api  ';
      expect(SettingsStore.migrateLegacyWorkerUrl(spaced, next), spaced);

      expect(SettingsStore.migrateLegacyWorkerUrl('', next), '');
    });
  });
}
