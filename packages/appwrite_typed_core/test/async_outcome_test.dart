import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:test/test.dart';

void main() {
  for (final (path, pattern, isOne) in [
    ('/', '/', true),
    ('/views', '/views', true),
    ('/views/', '/views', true),
    ('/views?limit=1', '/views', true),
    ('/reports/a%2Fb/views', r'/reports/$id/views', true),
    ('/reports/a/lines', r'/reports/$id/views', false),
    ('/reports', r'/reports/$id', false),
    ('/reports', r'/reports/$id?', true),
    ('/reports/a', r'/reports/$id?', true),
    ('/reports/a/b', r'/reports/$id?', false),
    ('/views', '/', false),
  ]) {
    test('`$path` is ${isOne ? '' : 'not '}a path of `$pattern`', () {
      expect(isPathOfRoute(path, pattern), isOne);
    });
  }
}
