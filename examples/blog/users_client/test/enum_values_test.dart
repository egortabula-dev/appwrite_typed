// Checks what an aggregate gives for a group of a value of an enum column
// the package was not generated with. Needs no server.

import 'package:flutter_test/flutter_test.dart';
import 'package:users_client/users_client.dart';

void main() {
  test('a group of a value added to the server later is still a group', () {
    final group = UsersByGender.fromMap(const {
      'gender': 'nonbinary',
      'count': 3,
      'averageAge': 30.5,
    });

    expect(group.gender, const UnknownValue<UserGender>('nonbinary'));
    expect(group.count, 3);
  });

  test('a group of a known value has its constant', () {
    final group = UsersByGender.fromMap(const {'gender': 'female', 'count': 1});

    expect(group.gender, const KnownValue(UserGender.female));
  });
}
