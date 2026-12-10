import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = '{"appwrite": "2.7", "tables": []}';

/// A spec of one package named `accounts_server` with [target] and the
/// `users` section [users].
String _spec({String target = 'server', String users = '{}'}) =>
    '''
appwrite: "2.7"
package: {name: accounts_server, target: $target}
users: $users
''';

Map<String, String> _generate(String users) =>
    generate(Spec.fromYaml(_spec(users: users)), Snapshot.fromJson(_snapshot));

/// [source] without whitespace, so a check does not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

void main() {
  group('the `users` section', () {
    test('gives a server package the client of the users of the project, '
        'with no tables', () {
      // Act
      final files = _generate('{}');

      // Assert
      final client = files['lib/src/project_users_client.dart']!;
      expect(client, contains('class ProjectUsersClient {'));
      expect(
        _squashed(client),
        contains('TaskEither<GetProjectUserException,AuthUser>getUser('),
      );
      expect(
        files['lib/accounts_server.dart'],
        contains('project_users_client'),
      );
      expect(files.keys, contains('lib/src/models/auth_user_id.dart'));
      expect(files.keys, isNot(contains('lib/src/models/auth_label.dart')));
      expect(
        files['lib/src/models/auth_user.dart'],
        contains('AuthAccount<AuthUserId, Unit, Never>'),
      );
    });

    test('gives the account of the caller, with the same types', () {
      // Act
      final files = _generate(
        '{labels: [admin], prefs: {theme: {type: enum, values: [light, dark], '
        'default: light}}}',
      );

      // Assert
      final caller = _squashed(files['lib/src/caller_account_client.dart']!);
      expect(
        caller,
        contains(
          'finalclassCallerAccountClientextendsCallerAccount<AuthUserId,'
          'AuthPrefs,AuthLabel>{',
        ),
      );
      expect(caller, contains('toPrefs:AuthPrefs.fromMap,'));
      expect(caller, contains("client:'CallerAccountClient',"));
      expect(
        files['lib/accounts_server.dart'],
        contains("export 'src/caller_account_client.dart';"),
      );
      // Without labels and prefs the types are Unit and Never.
      expect(
        _squashed(_generate('{}')['lib/src/caller_account_client.dart']!),
        allOf(
          contains('CallerAccount<AuthUserId,Unit,Never>'),
          contains('toPrefs:(_)=>unit,'),
        ),
      );
    });

    test('takes labels and prefs as `auth` does', () {
      // Act
      final files = _generate(
        '{labels: [admin], prefs: {theme: {type: enum, values: [light, dark], '
        'default: light}}}',
      );

      // Assert
      expect(files['lib/src/models/auth_label.dart'], contains('admin'));
      expect(files.keys, contains('lib/src/models/auth_prefs.dart'));
      expect(
        files['lib/src/models/auth_user.dart'],
        contains('AuthAccount<AuthUserId, AuthPrefs, AuthLabel>'),
      );
    });

    test('observes the calls, and repeats only the reads', () {
      // Act
      final client = _squashed(
        _generate('{}')['lib/src/project_users_client.dart']!,
      );

      // Assert
      expect(client, contains('targetKind:CallTargetKind.users'));
      expect(client, contains("method:'getUser'"));
      final reads = RegExp(
        'TaskEither<(GetProjectUser|ListProjectUsers)Exception,',
      ).allMatches(client).length;
      expect(reads, greaterThan(2));
      expect(RegExp(r'\.retried\(').allMatches(client).length, reads);
    });

    test('gives sessions, tokens, JWTs and impersonation', () {
      // Act
      final files = _generate('{}');

      // Assert
      final client = _squashed(files['lib/src/project_users_client.dart']!);
      for (final method in [
        '<GetProjectUserException,List<AuthUserSession>>getUserSessions(',
        '<UpdateProjectUserException,AuthUserSession>createUserSession(',
        'TaskEither<UpdateProjectUserException,Unit>deleteUserSession(',
        'TaskEither<UpdateProjectUserException,Unit>deleteUserSessions(',
        'TaskEither<UpdateProjectUserException,AuthUserToken>createUserToken(',
        'TaskEither<UpdateProjectUserException,AuthUserJwt>createUserJwt(',
        'TaskEither<UpdateProjectUserException,AuthUser>setImpersonator(',
      ]) {
        expect(client, contains(method));
      }
      expect(
        files['lib/src/models/auth_user.dart'],
        contains('typedef AuthUserSession = AuthSession<AuthUserId>;'),
      );
    });

    test('gives MFA, identities, memberships, targets, passkeys, import', () {
      // Act
      final files = _generate('{}');

      // Assert
      final client = _squashed(files['lib/src/project_users_client.dart']!);
      for (final method in [
        'Set<MfaFactor>>getUserMfaFactors(',
        'AuthUser>setUserMfa(',
        'List<String>>regenerateUserMfaRecoveryCodes(',
        'AuthUserMfaCode>getUserMfaChallengeCode(',
        'List<AuthUserIdentity>>getUserIdentities(',
        'List<AuthUserMembership>>getUserMemberships(',
        'AuthUserTarget>createUserTarget(',
        'AuthPasskey>renameUserPasskey(',
        'AuthUser>importUser({requiredStringemail,',
        'requiredHashedPasswordpassword,',
      ]) {
        expect(client, contains(method));
      }
      expect(client, contains('requiredMessagingProviderTypetype'));
    });

    test('belongs to a server package', () {
      expect(
        () => Spec.fromYaml(_spec(target: 'flutter')),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.toString(),
            'message',
            contains('belongs to a package with `target: server`'),
          ),
        ),
      );
    });

    test('refuses keys it does not know', () {
      expect(
        () => Spec.fromYaml(_spec(users: '{roles: [a]}')),
        throwsA(isA<GenerationException>()),
      );
    });
  });
}
