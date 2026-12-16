import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/core/models.dart';

void main() {
  test('StoreAppTemplate parses components and versions', () {
    final tpl = StoreAppTemplate.fromJson({
      'id': 'wordpress',
      'name': 'WordPress',
      'tagline': 'CMS',
      'description': 'WP + MySQL',
      'category': '建站与博客',
      'tags': ['CMS'],
      'icon': 'WP',
      'iconUrl': 'https://hostbox.virtheart.com/api/app-icons/wp.png',
      'color': '#21759b',
      'version': '7.1-apache',
      'components': [
        {
          'key': 'wordpress',
          'name': 'WordPress 主程序',
          'service': 'wordpress',
          'imageRepo': 'wordpress',
          'defaultVersion': '7.1-apache',
          'versions': ['7.1-apache', '7.0-apache'],
        },
        {
          'key': 'db',
          'name': 'MySQL 数据库',
          'service': 'db',
          'imageRepo': 'mysql',
          'defaultVersion': '8.4',
          'versions': ['8.4', '8.0'],
        },
      ],
      'params': [],
      'compose': 'services: {}',
    });
    expect(tpl.version, '7.1-apache');
    expect(tpl.iconUrl, 'https://hostbox.virtheart.com/api/app-icons/wp.png');
    expect(tpl.components.length, 2);
    expect(tpl.components[1].key, 'db');
    expect(tpl.components[1].versions, ['8.4', '8.0']);
  });

  test('StoreUpdateInfo tracks global and component-level pinning', () {
    final globalPinned = StoreUpdateInfo.fromJson({
      'managed': true,
      'templateId': 'redis',
      'appName': 'Redis',
      'currentVersion': '7.4-alpine',
      'latestVersion': '8.6-alpine',
      'pinned': true,
      'available': false,
    });
    expect(globalPinned.anyPinned, isTrue);
    expect(globalPinned.available, isFalse);

    final partialPinned = StoreUpdateInfo.fromJson({
      'managed': true,
      'templateId': 'wordpress',
      'appName': 'WordPress',
      'currentVersion': '7.0-apache',
      'latestVersion': '7.1-apache',
      'pinned': false,
      'pinnedComponents': {'db': true, 'wordpress': false},
      'componentVersions': {'wordpress': '7.0-apache', 'db': '8.0'},
      'available': true,
    });
    expect(partialPinned.anyPinned, isTrue);
    expect(partialPinned.pinnedComponents['db'], isTrue);
    expect(partialPinned.pinnedComponents.containsKey('wordpress'), isFalse);
    expect(partialPinned.componentVersions['db'], '8.0');
  });
}
