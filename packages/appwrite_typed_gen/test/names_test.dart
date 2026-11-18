import 'package:appwrite_typed_gen/src/names.dart';
import 'package:test/test.dart';

void main() {
  group('singular', () {
    const cases = {
      'orders': 'order',
      'users': 'user',
      'companies': 'company',
      'addresses': 'address',
      'boxes': 'box',
      'branches': 'branch',
      'statuses': 'status',
      'people': 'person',
      'movies': 'movie',
      'order_items': 'order_item',
      'team_people': 'team_person',
      'news': 'news',
      'series': 'series',
      'address': 'address',
      'status': 'status',
      'analysis': 'analysis',
      'houses': 'house',
      'data': 'data',
    };
    for (final MapEntry(key: plural, value: expected) in cases.entries) {
      test('$plural → $expected', () => expect(singular(plural), expected));
    }
  });
}
