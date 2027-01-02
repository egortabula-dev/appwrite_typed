import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:test/test.dart';

void main() {
  test('pathWithQuery encodes the names and the values', () {
    final path = pathWithQuery('/reports', {'a': 'x&y=1 +%', 'b': 'é'});

    expect(path, '/reports?a=x%26y%3D1%20%2B%25&b=%C3%A9');
    expect(Uri.splitQueryString(Uri.parse(path).query), {
      'a': 'x&y=1 +%',
      'b': 'é',
    });
    expect(pathWithQuery('/reports', {}), '/reports');
  });
}
