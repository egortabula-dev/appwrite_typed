import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:test/test.dart';

void main() {
  group('RowPermissions', () {
    test('private gives everything to the owner alone', () {
      expect(RowPermissions.private(ownerId: 'u1'), [
        'read("user:u1")',
        'update("user:u1")',
        'delete("user:u1")',
      ]);
    });

    test('publicRead lets everyone read and the owner write', () {
      expect(RowPermissions.publicRead(ownerId: 'u1'), [
        'read("any")',
        'update("user:u1")',
        'delete("user:u1")',
      ]);
    });

    test('usersRead lets signed-in users read and the owner write', () {
      expect(RowPermissions.usersRead(ownerId: 'u1'), [
        'read("users")',
        'update("user:u1")',
        'delete("user:u1")',
      ]);
    });

    test('teamRead lets the team read and the owner write', () {
      expect(
        RowPermissions.teamRead(teamId: const TeamId('t1'), ownerId: 'u1'),
        [
          'read("team:t1")',
          'update("user:u1")',
          'delete("user:u1")',
        ],
      );
    });

    test('team gives everything to the team', () {
      expect(RowPermissions.team(teamId: const TeamId('t1')), [
        'read("team:t1")',
        'update("team:t1")',
        'delete("team:t1")',
      ]);
    });

    test('readOnly lets everyone read and nobody write', () {
      expect(RowPermissions.readOnly(), ['read("any")']);
    });

    test('no set tries to grant create, which a row cannot carry', () {
      final all = [
        ...RowPermissions.private(ownerId: 'u'),
        ...RowPermissions.publicRead(ownerId: 'u'),
        ...RowPermissions.usersRead(ownerId: 'u'),
        ...RowPermissions.teamRead(teamId: const TeamId('t'), ownerId: 'u'),
        ...RowPermissions.team(teamId: const TeamId('t')),
        ...RowPermissions.readOnly(),
      ];

      expect(
        all.where((permission) => permission.startsWith('create')),
        isEmpty,
      );
    });
  });
}
