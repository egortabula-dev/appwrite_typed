import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

const _snapshot = r'''
{"appwrite": "2.8",
 "tables": [
  {"$id": "posts", "columns": [
    {"key": "title", "type": "varchar", "size": 255, "required": true},
    {"key": "likes", "type": "integer", "required": true},
    {"key": "key", "type": "string", "format": "enum", "elements": ["a", "b"], "required": false},
    {"key": "coverId", "type": "varchar", "size": 36, "required": false}
  ]}
 ],
 "buckets": [
  {"$id": "covers", "maximumFileSize": 1000, "allowedFileExtensions": ["png"],
   "fileSecurity": true, "transformations": true}
 ]}''';

/// A spec of one package named `posts_server` with [target] and [rest]
/// added to its settings.
String _spec({String target = 'server', String rest = ''}) =>
    '''
appwrite: "2.8"
package: {name: posts_server, target: $target}
tables:
  posts:
    operations: [get, list, create, update, upsert, delete]
$rest''';

Map<String, String> _generate([String rest = '']) =>
    generate(Spec.fromYaml(_spec(rest: rest)), Snapshot.fromJson(_snapshot));

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (error) => error.toString(),
    'message',
    contains(fragment),
  ),
);

/// The message of what [run] throws.
String _error(void Function() run) {
  try {
    run();
  } on GenerationException catch (error) {
    return error.toString();
  }
  fail('Nothing was thrown.');
}

/// [source] without whitespace, so a check does not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

void main() {
  group('a package with `target: server`', () {
    test('imports dart_appwrite and the server core, not the Flutter '
        'ones', () {
      // Act
      final files = _generate();

      // Assert
      final client = files['lib/src/posts_client.dart']!;
      expect(
        client,
        contains("import 'package:dart_appwrite/dart_appwrite.dart';"),
      );
      expect(
        files['lib/posts_server.dart'],
        contains(
          "export 'package:appwrite_typed_server/appwrite_typed_server.dart';",
        ),
      );
      for (final MapEntry(key: path, value: source) in files.entries) {
        expect(source, isNot(contains('package:appwrite/')), reason: path);
        expect(
          source,
          isNot(contains('package:appwrite_typed/')),
          reason: path,
        );
      }
    });

    test('has a constructor Dart 3.8 compiles: public parameters set in '
        'the initializer list', () {
      // Act
      final client = _squashed(_generate()['lib/src/posts_client.dart']!);

      // Assert
      expect(
        client,
        contains(
          'constPostsClient({requiredTablesDBtablesDB,'
          'requiredStringdatabaseId,'
          'Option<ClientObserver>observer=constOption.none(),'
          'Option<Duration>timeout=constSome(defaultCallTimeout),'
          'Option<RetryPolicy>retry=constOption.none(),})'
          ':_tablesDB=tablesDB,_databaseId=databaseId,'
          '_observer=observer,_timeout=timeout,_retry=retry;',
        ),
      );
      // Private named parameters are Dart 3.12; positional ones are older.
      expect(client, isNot(contains('required this._')));
    });

    test('stages its writes in a transaction and gives them as operations, '
        'on Dart 3.8', () {
      // Act
      final client = _generate()['lib/src/posts_client.dart']!;

      // Assert
      expect(client, contains('StagedPostsClient staged(TransactionId'));
      expect(client, contains('PostsClientOperations get operations'));
      expect(client, contains('transactionId: _transactionId.value,'));
      expect(
        client,
        contains("import 'package:dart_appwrite/dart_appwrite.dart';"),
      );
      expect(client, isNot(contains('package:appwrite/')));
    });

    test('is created with a pubspec on Dart 3.8 and dart_appwrite', () {
      // Act
      final pubspec = _generate()['pubspec.yaml']!;

      // Assert
      expect(pubspec, contains('sdk: ^3.8.0'));
      expect(pubspec, contains('dart_appwrite: $dartAppwriteSdkVersion'));
      expect(pubspec, contains('appwrite_typed_server:'));
      expect(pubspec, isNot(contains('flutter')));
      expect(pubspec, isNot(contains('appwrite_typed:')));
    });

    test('pins the dart_appwrite of the server core', () {
      // Arrange
      final core =
          loadYaml(
                File(
                  '../appwrite_typed_server/pubspec.yaml',
                ).readAsStringSync(),
              )
              as YamlMap;

      // Assert
      expect(
        (core['dependencies'] as YamlMap)['dart_appwrite'],
        dartAppwriteSdkVersion,
      );
    });

    for (final (what, rest, message) in [
      (
        'auth',
        'auth: {}\n',
        '`auth`, the account of the user, belongs to a package with '
            '`target: flutter`',
      ),
    ]) {
      test('refuses $what', () {
        expect(
          () => Spec.fromYaml(_spec(rest: rest)),
          _fails(message),
        );
      });
    }

    test('gives a function a client that also reads and deletes the '
        'executions of everybody', () {
      // Act
      final files = _generate(
        'functions:\n'
        '  reports:\n'
        '    routes:\n'
        '      ping: {method: GET, path: /ping}\n',
      );

      // Assert
      final client = _squashed(files['lib/src/reports_function_client.dart']!);
      expect(client, contains('classReportsFunctionClient{'));
      expect(
        client,
        contains('TaskEither<DeleteExecutionException,Unit>deleteExecution({'),
      );
      expect(client, contains('Option<ClientObserver>observer='));
      expect(
        files['lib/src/reports_function_client.dart'],
        contains("import 'package:dart_appwrite/enums.dart';"),
      );
    });

    test('gives teams a client that manages any team with the key, typed '
        'by the roles and preferences of the spec', () {
      // Act
      final files = _generate(
        'teams:\n'
        '  roles: [agent]\n'
        '  prefs:\n'
        '    plan: {type: enum, values: [free, pro], default: free}\n',
      );

      // Assert
      final client = _squashed(files['lib/src/project_teams_client.dart']!);
      expect(files, isNot(contains('lib/src/teams_client.dart')));
      expect(client, contains('classProjectTeamsClient{'));
      expect(
        client,
        contains('finalProjectTeams<AuthUserId,TeamRole,TeamPrefs>_teams;'),
      );
      expect(client, contains('requiredNewTeamMember<AuthUserId>who,'));
      expect(client, contains('Set<TeamRole>roles=const{},'));
      expect(
        client,
        contains('TaskEither<UpdateProjectTeamException,TeamPrefs>'),
      );
      expect(client, contains('Option<ClientObserver>observer='));
      expect(
        files['lib/src/models/auth_user_id.dart'],
        contains('extension type const AuthUserId'),
      );
      expect(
        files['lib/posts_server.dart'],
        contains("export 'src/project_teams_client.dart';"),
      );
    });

    test('takes the id of a user from `users` when the package has both', () {
      // Act
      final files = _generate('users: {}\nteams: {}\n');

      // Assert
      expect(files['lib/src/models/auth_user_id.dart'], isNotNull);
      final client = _squashed(files['lib/src/project_teams_client.dart']!);
      expect(
        client,
        contains('finalProjectTeams<AuthUserId,TeamRole,Unit>_teams;'),
      );
    });

    test('gives messaging a client that sends and manages the topics of '
        'the spec, with the pushes of the spec as data', () {
      // Act
      final files = _generate(
        'users: {}\n'
        'messaging:\n'
        '  topics: [news]\n'
        '  push:\n'
        '    promo:\n'
        '      code: string\n'
        '      percent: {type: int, optional: true}\n',
      );

      // Assert
      final client = _squashed(
        files['lib/src/project_messaging_client.dart']!,
      );
      expect(files, isNot(contains('lib/src/messaging_client.dart')));
      expect(client, contains('classProjectMessagingClient{'));
      expect(client, contains('Option<PushData>data=constOption.none(),'));
      expect(client, contains('List<MessagingTopic>topics=const[],'));
      expect(client, contains('List<AuthUserId>users=const[],'));
      expect(client, contains('[for(finaluserinusers)user.value]'));
      expect(client, contains('Option<ClientObserver>observer='));
      expect(client, contains('createTopic(MessagingTopictopic,'));
      expect(client, contains('getSubscribers(MessagingTopictopic,'));
      final library = files['lib/posts_server.dart']!;
      expect(library, contains("export 'src/project_messaging_client.dart';"));
      final push = _squashed(files['lib/src/models/push_data.dart']!);
      expect(push, contains('sealedclassPushData{'));
      expect(push, contains('finalclassPromoPushextendsPushData{'));
      expect(push, contains("'type':'promo',"));
      expect(
        push,
        contains(r"if(percentcaseSome(:finalvalue))'percent':'$value',"),
      );
    });

    test('gives messaging without pushes a map of text as the data, and '
        'users by their ids as text', () {
      // Act
      final files = _generate('messaging:\n  topics: [news]\n');

      // Assert
      final client = _squashed(
        files['lib/src/project_messaging_client.dart']!,
      );
      expect(client, contains('Map<String,String>data=const{},'));
      expect(client, contains('List<String>users=const[],'));
      expect(files, isNot(contains('lib/src/models/push_data.dart')));
    });

    test('gives a bucket a client Dart 3.8 compiles, with the files of a '
        'table typed by it', () {
      // Act
      final files = _generate(
        '    files: {coverId: covers}\n'
        'buckets:\n'
        '  covers:\n'
        '    model: Cover\n'
        '    operations: [upload, get, list, update, delete, download, view, '
        'preview]\n',
      );

      // Assert
      final client = _squashed(files['lib/src/covers_client.dart']!);
      expect(
        client,
        contains("import'package:dart_appwrite/dart_appwrite.dart';"),
      );
      expect(
        client,
        contains(
          "import'package:appwrite_typed_server/appwrite_typed_server.dart';",
        ),
      );
      expect(client, contains('Option<Duration>timeout=constSome('));
      expect(client, isNot(contains('this._')));
      expect(client, contains('Option<String>folder=constOption.none(),'));
      expect(client, isNot(contains('Realtime')));
      expect(
        _squashed(files['lib/src/models/post_document.dart']!),
        contains('Option<CoverId>coverId'),
      );
    });

    test('gives a bucket with `tokens` the file tokens, typed by its ids', () {
      // Act
      final files = _generate(
        'buckets:\n'
        '  covers:\n'
        '    model: Cover\n'
        '    operations: [get, tokens]\n',
      );

      // Assert
      final client = _squashed(files['lib/src/covers_client.dart']!);
      expect(client, contains('requiredTokenstokens,'));
      for (final method in [
        'PartialList<CoverToken>>getCoverTokens(',
        'CoverToken>createCoverToken(',
        'CoverToken>getCoverToken({requiredFileTokenIdtokenId',
        'CoverToken>updateCoverToken(',
        'Unit>deleteCoverToken(',
      ]) {
        expect(client, contains(method));
      }
      expect(
        _squashed(files['lib/src/models/cover_file.dart']!),
        contains('typedefCoverToken=FileToken<CoverId>;'),
      );
    });

    test('refuses `tokens` in a Flutter package', () {
      expect(
        () => Spec.fromYaml(
          _spec(
            target: 'flutter',
            rest: 'buckets:\n  covers:\n    operations: [get, tokens]\n',
          ),
        ),
        _fails('bucket `covers` lists `tokens`'),
      );
    });

    test('refuses a bucket that watches files', () {
      expect(
        () => Spec.fromYaml(
          _spec(rest: 'buckets:\n  covers:\n    operations: [get, watch]\n'),
        ),
        _fails('bucket `covers` cannot `watch` files'),
      );
    });

    test('without tables is told it needs them, and not that it needs '
        '`auth`', () {
      // Act
      final error = _error(
        () => Spec.fromYaml(
          'appwrite: "2.8"\n'
          'package: {name: posts_server, target: server}\n'
          'functions: {}\n',
        ),
      );

      // Assert
      expect(
        error,
        contains(
          'needs a `tables` mapping, a `buckets` mapping, a `users` mapping, '
          'a `messaging` mapping, a `teams` mapping, a `functions` mapping, a '
          '`vectors` mapping, or several of them',
        ),
      );
      expect(error, isNot(contains('needs `auth`')));
    });

    test('may take a name only the Flutter runtime declares', () {
      // Act: `PresenceClient` is declared by `appwrite_typed` alone.
      final files = generate(
        Spec.fromYaml(
          _spec().replaceFirst(
            '  posts:\n',
            '  posts:\n    plural: Presence\n',
          ),
        ),
        Snapshot.fromJson(_snapshot),
      );

      // Assert
      expect(
        files['lib/src/presence_client.dart'],
        contains('class PresenceClient'),
      );
    });

    test('may not take a name of the server runtime, and says which', () {
      // The enum of the column `key` of the model `Missing` is `MissingKey`.
      expect(
        () => generate(
          Spec.fromYaml(
            _spec().replaceFirst(
              '  posts:\n',
              '  posts:\n    model: Missing\n',
            ),
          ),
          Snapshot.fromJson(_snapshot),
        ),
        _fails('which the runtime package appwrite_typed_server declares'),
      );
    });

    test('refuses a table that watches rows or declares streams', () {
      expect(
        () => Spec.fromYaml(
          _spec().replaceFirst('delete]', 'delete, watch]'),
        ),
        _fails(
          'table `posts` cannot `watch` rows, keep lists of them `live`, or '
          'declare `streams` or `liveQueries`',
        ),
      );
    });

    test('is `flutter` or `server`, nothing else', () {
      expect(
        () => Spec.fromYaml(_spec(target: 'web')),
        _fails('`target` is `flutter` or `server`, not `web`'),
      );
    });

    test('is a Flutter package when `target` is not given', () {
      // Act
      final spec = Spec.fromYaml(
        _spec().replaceFirst(', target: server', ''),
      );

      // Assert
      expect(spec.target, Target.flutter);
    });
  });

  group('the pubspec of a server package', () {
    late Directory directory;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('server_target_');
      File(
        p.join(directory.path, 'appwrite_typed.yaml'),
      ).writeAsStringSync(_spec());
      File(
        p.join(directory.path, 'schema.snapshot.json'),
      ).writeAsStringSync(_snapshot);
    });

    tearDown(() => directory.deleteSync(recursive: true));

    String spec() => p.join(directory.path, 'appwrite_typed.yaml');

    File pubspec() =>
        File(p.join(directory.path, 'posts_server', 'pubspec.yaml'));

    test('is resolved with dart, not flutter', () {
      // Act
      final package =
          generateProject(spec())[p.join(
            directory.path,
            'posts_server',
          )]!;

      // Assert
      expect(package.build, GeneratedPackage.functionBuild);
    });

    test('is taken as it is created', () {
      // Arrange
      generateToDisk(spec());

      // Act and assert
      expect(() => generateProject(spec()), returnsNormally);
    });

    for (final (what, edit, message) in [
      (
        'no dart_appwrite',
        (String pubspec) =>
            pubspec.replaceFirst(RegExp('  dart_appwrite: .*\n'), ''),
        '`dart_appwrite` is not a dependency',
      ),
      (
        'no server core',
        (String pubspec) => pubspec.replaceFirst(
          RegExp(r'  appwrite_typed_server:\n    path: .*\n'),
          '',
        ),
        '`appwrite_typed_server` is not a dependency',
      ),
    ]) {
      test('stops the run when it has $what', () {
        // Arrange
        generateToDisk(spec());
        pubspec().writeAsStringSync(edit(pubspec().readAsStringSync()));

        // Act and assert
        expect(() => generateProject(spec()), _fails(message));
      });
    }
  });
}
