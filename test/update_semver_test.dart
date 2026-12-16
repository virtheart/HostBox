import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/core/models.dart';

void main() {
  group('isNewerSemver', () {
    test('compares standard versions and prefixes', () {
      expect(isNewerSemver('0.1.2', '0.1.0'), isTrue);
      expect(isNewerSemver('0.2.0', '0.1.9'), isTrue);
      expect(isNewerSemver('v0.1.2', '0.1.1'), isTrue);
      expect(isNewerSemver('0.1.1', '0.1.1-rc1'), isTrue);
      expect(isNewerSemver('0.1.1', '0.1.1'), isFalse);
      expect(isNewerSemver('0.1.0', '0.1.1'), isFalse);
      expect(isNewerSemver('0.1.2', 'dev'), isFalse);
      expect(isNewerSemver('', '0.1.0'), isFalse);
    });

    test('parses UpdateInfo fields cleanly', () {
      final info = UpdateInfo.fromJson({
        'configured': true,
        'usingDefault': true,
        'current': '0.1.0',
        'latest': '0.1.2',
        'notes': '支持在线一键更新',
        'url': 'https://hostbox.virtheart.com/api/download/0.1.2/hostbox_linux_amd64',
        'sha256': 'deadbeef',
        'size': 64000000,
        'arch': 'amd64',
        'available': true,
        'canUpgrade': true,
      });
      expect(info.configured, isTrue);
      expect(info.usingDefault, isTrue);
      expect(info.canUpgrade, isTrue);
      expect(info.size, 64000000);
      expect(info.arch, 'amd64');
    });
  });
}
