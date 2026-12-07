import 'package:cabinet_app/user_cache/prefs_user_cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('PrefsUserCache', () {
    test('reads nothing from empty preferences', () async {
      SharedPreferences.setMockInitialValues({});
      final cache = PrefsUserCache(await SharedPreferences.getInstance());

      expect(await cache.read(), isNull);
    });

    test('reads back what was written until it is cleared', () async {
      SharedPreferences.setMockInitialValues({});
      final cache = PrefsUserCache(await SharedPreferences.getInstance());

      await cache.write('{"id":"user-1"}');
      expect(await cache.read(), '{"id":"user-1"}');

      await cache.clear();
      expect(await cache.read(), isNull);
    });
  });
}
