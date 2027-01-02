import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:test/test.dart';

void main() {
  group('newRelatedRow', () {
    test('writes out `write`, which the server keeps as it is there', () {
      final row = {
        'title': 'Child',
        r'$permissions': ['read("any")', 'write("user:a")', 'update("user:a")'],
      };

      expect(newRelatedRow(row), {
        'title': 'Child',
        r'$permissions': [
          'read("any")',
          'update("user:a")',
          'delete("user:a")',
        ],
      });
      expect(row[r'$permissions'], contains('write("user:a")'));
    });

    test('tells no permissions from permissions that are not given', () {
      expect(newRelatedRow({r'$permissions': <String>[]}), {
        r'$permissions': <String>[],
      });
      expect(newRelatedRow({'title': 'Child'}), {'title': 'Child'});
    });
  });
}
