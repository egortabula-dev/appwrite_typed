import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _body = '''
package: {name: a, directory: a}
tables: {notes: {}}
''';

ProjectSpec _spec(String server) =>
    ProjectSpec.fromYaml('appwrite: "2.7"\n$server$_body');

final ProjectSpec _several = _spec('''
environments:
  dev: {endpoint: https://dev.example.com/v1, project: demo-dev, database: main}
  prod: {endpoint: https://example.com/v1, project: demo, database: live}
pullFrom: dev
''');

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (error) => error.message,
    'message',
    contains(fragment),
  ),
);

void main() {
  group('`environments` of a spec', () {
    test('name the servers of the project, in the order of the file', () {
      expect(
        [
          for (final environment in _several.environments)
            (
              environment.name,
              environment.endpoint,
              environment.project,
              environment.database,
            ),
        ],
        [
          ('dev', 'https://dev.example.com/v1', 'demo-dev', 'main'),
          ('prod', 'https://example.com/v1', 'demo', 'live'),
        ],
      );
    });

    test('are empty for a spec that describes its server at the top', () {
      expect(_spec('endpoint: https://e/v1\n').environments, isEmpty);
    });

    test('do not stand next to a server described at the top', () {
      expect(
        () => _spec('''
database: main
environments:
  dev: {endpoint: https://dev.example.com/v1, project: demo}
pullFrom: dev
'''),
        _fails('With `environments`, `database` goes under each environment'),
      );
    });

    test('need an endpoint and a project each, and take no other key', () {
      expect(
        () => _spec('environments:\n  dev: {project: demo}\n'),
        _fails('Environment `dev` needs `endpoint`'),
      );
      expect(
        () => _spec('environments:\n  dev: {endpoint: https://e/v1}\n'),
        _fails('Environment `dev` needs `project`'),
      );
      expect(
        () => _spec(
          'environments:\n'
          '  dev: {endpoint: https://e/v1, project: p, key: secret}\n',
        ),
        _fails('Environment `dev`: unknown key `key`'),
      );
    });

    test('are named so that a variable can be named after each', () {
      for (final name in ['Prod', 'my-env', '1st', 'all']) {
        expect(
          () => _spec(
            'environments:\n'
            '  "$name": {endpoint: https://e/v1, project: p}\n',
          ),
          _fails('`$name` cannot name an environment'),
          reason: name,
        );
      }
    });

    test('are not an empty mapping', () {
      expect(
        () => _spec('environments: {}\n'),
        _fails('names the servers of the project, at least one'),
      );
    });

    test('say which of them the schema is pulled from', () {
      expect(_several.pullFrom, 'dev');
      expect(
        () => _spec(
          'environments:\n'
          '  dev: {endpoint: https://e/v1, project: p, database: d}\n',
        ),
        _fails('A spec with `environments` needs `pullFrom`'),
      );
      expect(
        () => _spec(
          'environments:\n'
          '  dev: {endpoint: https://e/v1, project: p, database: d}\n'
          'pullFrom: dve\n',
        ),
        throwsA(
          isA<GenerationException>()
              .having(
                (error) => error.message,
                'message',
                '`pullFrom`: there is no environment `dve`. Known: `dev`.',
              )
              .having((error) => error.hint, 'hint', 'Did you mean `dev`?'),
        ),
      );
      expect(
        () => _spec('endpoint: https://e/v1\npullFrom: dev\n'),
        _fails('`pullFrom` names one of `environments`'),
      );
    });

    test('need a database each when the spec has tables', () {
      expect(
        () => _spec(
          'environments:\n'
          '  dev: {endpoint: https://e/v1, project: p, database: d}\n'
          '  prod: {endpoint: https://e/v1, project: p}\n'
          'pullFrom: dev\n',
        ),
        _fails('Environment `prod` needs `database`: the spec has tables'),
      );
      // A spec that reads no table needs none.
      expect(
        ProjectSpec.fromYaml('''
appwrite: "2.7"
environments:
  dev: {endpoint: https://e/v1, project: p}
pullFrom: dev
package: {name: a, directory: a}
auth: {methods: [anonymous]}
''').environments.single.database,
        isNull,
      );
    });
  });

  group('the server of a spec without `environments`', () {
    test('takes what the spec leaves out from the variables, the database '
        'too', () {
      final server = environmentsOf(_spec('project: from-spec\n'), const {
        'APPWRITE_ENDPOINT': 'https://e/v1',
        'APPWRITE_PROJECT': 'from-variable',
        'APPWRITE_DATABASE': 'main',
        'APPWRITE_API_KEY': 'k',
      }).single;

      expect(server.name, isNull);
      expect(server.endpoint, 'https://e/v1');
      // What the spec says wins.
      expect(server.project, 'from-spec');
      expect(server.database, 'main');
      expect(server.apiKey, 'k');
    });

    test('takes no `--env`', () {
      final spec = _spec('endpoint: https://e/v1\n');

      expect(
        () => environmentOf(spec, const {}, selected: 'dev'),
        _fails('The spec has no `environments`'),
      );
      expect(
        () => checkedEnvironmentsOf(spec, const {}, selected: 'all'),
        _fails('The spec has no `environments`'),
      );
    });

    test('is the one the schema is pulled from', () {
      final spec = _spec('endpoint: https://e/v1\n');

      expect(pullEnvironmentOf(spec, const {}).endpoint, 'https://e/v1');
    });
  });

  group('the key of an environment', () {
    test('comes from the variable named after it and from no other: the '
        'key of one server is not sent to another', () {
      final [dev, prod] = environmentsOf(_several, const {
        'APPWRITE_API_KEY_DEV': 'dev-key',
        'APPWRITE_API_KEY': 'the key of some server',
      });

      expect(dev.apiKey, 'dev-key');
      expect(prod.apiKey, isNull);
      expect(
        () => sourceFor(prod),
        _fails('Set the APPWRITE_API_KEY_PROD environment variable'),
      );
    });

    test('is not one that is set to nothing', () {
      final prod = environmentsOf(_several, const {
        'APPWRITE_API_KEY_PROD': '',
      }).last;

      expect(prod.apiKey, isNull);
    });

    test('does not come with the settings of another server: the variables '
        'that fill a spec without environments are not read', () {
      final prod = environmentsOf(_several, const {
        'APPWRITE_ENDPOINT': 'https://elsewhere/v1',
        'APPWRITE_PROJECT': 'other',
        'APPWRITE_DATABASE': 'other',
      }).last;

      expect(prod.endpoint, 'https://example.com/v1');
      expect(prod.project, 'demo');
      expect(prod.database, 'live');
    });
  });

  group('the environment of a command', () {
    test('the schema is pulled from the one `pullFrom` names', () {
      expect(pullEnvironmentOf(_several, const {}).name, 'dev');
    });

    test('a command that works on one server is told which with `--env`', () {
      expect(environmentOf(_several, const {}, selected: 'prod').name, 'prod');
      expect(
        () => environmentOf(_several, const {}, selected: null),
        _fails('say which one with `--env <name>`. Known: `dev`, `prod`.'),
      );
      expect(
        () => environmentOf(_several, const {}, selected: 'all'),
        _fails('works on one environment at a time'),
      );
    });

    test('`check` takes every environment, when asked to and when told '
        'nothing, or the one it is given', () {
      List<String?> checked(String? selected) => [
        for (final environment in checkedEnvironmentsOf(
          _several,
          const {},
          selected: selected,
        ))
          environment.name,
      ];

      expect(checked(null), ['dev', 'prod']);
      expect(checked('all'), ['dev', 'prod']);
      expect(checked('prod'), ['prod']);
    });

    test('a name the spec does not have is told, with the one that was '
        'meant', () {
      expect(
        () => checkedEnvironmentsOf(_several, const {}, selected: 'prd'),
        throwsA(
          isA<GenerationException>()
              .having(
                (error) => error.message,
                'message',
                'The spec has no environment `prd`. Known: `dev`, `prod`.',
              )
              .having((error) => error.hint, 'hint', 'Did you mean `prod`?'),
        ),
      );
    });
  });
}
