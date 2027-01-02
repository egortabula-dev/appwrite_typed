import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

const _head = '''
appwrite: "2.8"
package:
  name: orders_client
''';

/// The problems of [source], which must have some.
List<Problem> _problemsOf(String source) {
  try {
    ProjectSpec.fromYaml(source, sourceUrl: Uri.parse('spec.yaml'));
  } on GenerationException catch (error) {
    return error.problems;
  }
  fail('The spec was read without a problem.');
}

/// The line of the spec, counted from one, [problem] points at.
int _line(Problem problem) => problem.span!.start.line + 1;

void main() {
  group('a spec of the wrong shape', () {
    // Each of these used to end in a cast error of Dart with a stack trace.
    const cases = {
      'a list where a table is described': (
        'tables:\n  orders: [get, list]\n',
        'Table `orders` must be a mapping, but is a list.',
        5,
      ),
      'a number where the endpoint is': (
        'endpoint: 5\ntables: {orders: }\n',
        'The spec: `endpoint` must be text, but is a number.',
        4,
      ),
      '`core`, which pubspec.yaml says now': (
        'core: {path: ../core}\ntables: {orders: }\n',
        r'The spec: unknown key `core`. Known keys: $schema, appwrite, auth, '
            'awgen, buckets, checkValues, database, endpoint, environments, '
            'functions, messaging, package, project, pullFrom, schema, '
            'settings, snapshot, structs, tables, teams, testing, users, '
            'vectors, workspace.',
        4,
      ),
      'text where true or false goes': (
        'tables:\n  orders:\n    client: no\n',
        'Table `orders`: `client` must be `true` or `false`, but is text.',
        6,
      ),
      'one filter written without a list': (
        'tables:\n  orders:\n    queries:\n      unpaid:\n'
            '        where: isPaid == false\n',
        'Query `orders.unpaid`: `where` must be a list, but is text.',
        8,
      ),
      'a list of queries': (
        'tables:\n  orders:\n    queries: [unpaid]\n',
        'Table `orders`: `queries` must be a mapping, but is a list.',
        6,
      ),
      'a mapping where a column is named': (
        'tables:\n  orders:\n    columns: [title, {a: b}]\n',
        'Table `orders`: an item of `columns` must be text, but is a mapping.',
        6,
      ),
      'a list as the key of a table': (
        'tables:\n  [a, b]: {}\n',
        'The spec: `tables`: a key must be text.',
        5,
      ),
      'text where the labels are listed': (
        'auth:\n  methods: [anonymous]\n  labels: admin\n',
        '`auth`: `labels` must be a list, but is text.',
        6,
      ),
    };
    for (final MapEntry(key: name, value: (body, message, line))
        in cases.entries) {
      test(name, () {
        final problem = _problemsOf('$_head$body').single;
        expect(problem.message, message);
        expect(_line(problem), line);
      });
    }

    test('a file that is not YAML says where it stops being one', () {
      final problem = _problemsOf('${_head}tables: [a\n').single;
      expect(problem.message, startsWith('The spec is not valid YAML: '));
      expect(problem.span, isNotNull);
    });

    test('an empty file is not a spec', () {
      expect(
        _problemsOf('').single.message,
        'The spec must be a YAML mapping.',
      );
    });
  });

  group('a number written where a name goes', () {
    test('is taken when it reads the way it is written', () {
      final spec = ProjectSpec.fromYaml(
        'appwrite: 2.7\nproject: 123456\npackage: {name: a}\ntables: {7: }\n',
      );
      expect(spec.appwrite, '2.7');
      expect(spec.project, '123456');
      expect(spec.tableIds, ['7']);
    });

    test('has to be in quotes when YAML reads it into something else', () {
      for (final written in ['2.10', '007', '&line 2.7']) {
        final problem = _problemsOf(
          'appwrite: $written\npackage: {name: a}\ntables: {t: }\n',
        ).single;
        expect(
          problem.message,
          'The spec: `appwrite` must be text, but is a number.',
        );
        expect(problem.hint, 'Write it in quotes.');
      }
    });
  });

  group('the keys the spec knows at a place', () {
    test('do not depend on where the reading stopped', () {
      // The name of the package is wrong, which ends the package before
      // `tables` is read; `tables` is still a key of the spec.
      final problems = _problemsOf(
        'appwrite: "2.8"\npackage:\n  name: Orders-Client\n'
        'tables:\n  orders:\nbuckets: [a]\n',
      );
      expect(problems.single.message, contains('the name of a package'));
    });

    test('are named with a misspelled one, also when the right one is then '
        'missing', () {
      final problems = _problemsOf(
        'appwrite: "2.8"\npackages:\n  a:\n    tabels:\n      orders:\n',
      );
      expect(problems.map((problem) => problem.message), [
        contains('needs a `tables` mapping'),
        contains('unknown key `tabels`'),
      ]);
      expect(problems.last.hint, 'Did you mean `tables`?');
    });

    test('a key with nothing under it is the same as no key', () {
      final spec = Spec.fromYaml(
        '${_head}tables:\n  orders:\n    queries:\n      late:\n'
        '        relations:\n        where: [isPaid == true]\n'
        '  customers:\n    client: false\n    operations:\n',
      );
      expect(spec.tables.first.queries.single.model, isNull);
      expect(spec.tables.last.hasClient, isFalse);
    });

    test('a value the spec needs is asked for at its key', () {
      final problem = _problemsOf('${_head}appwrite:\ntables: {t: }\n').first;
      // The first `appwrite` of the head is a duplicate key here, so take a
      // spec with the one empty key.
      expect(problem.span, isNotNull);
      final empty = _problemsOf(
        'package: {name: a}\nappwrite:\ntables: {t: }\n',
      ).single;
      expect(empty.message, 'The spec needs a `appwrite` value.');
      expect(_line(empty), 2);
    });
  });

  test('the parts of `auth` are read on their own, each mistake at its '
      'place', () {
    final problems = _problemsOf('''
${_head}auth:
  methods:
    - anonymous
    - oauthBrowser: [google, gogle]
  labels: [admin, admin]
  features: [jtw]
  prefs:
    Theme: string
    size: {type: int, default: big}
''');
    expect(problems.map(_line), [7, 8, 9, 11, 12]);
    expect(problems.map((problem) => problem.span!.text), [
      'gogle',
      'admin',
      'jtw',
      'Theme',
      'big',
    ]);
    expect(problems.first.hint, 'Did you mean `google`?');
  });

  test('a method that takes no settings says so', () {
    expect(
      _problemsOf(
        '${_head}auth: {methods: [{emailPassword: {a: 1}}]}',
      ).single.message,
      '`auth.methods`: `emailPassword` takes no settings.',
    );
  });

  test('every problem of the spec is reported in one go, in the order of '
      'the file', () {
    final problems = _problemsOf('''
${_head}endpoint: 5
databse: production
tables:
  orders:
    oprations: [get]
    client: no
    queries:
      unpaid: [isPaid == false]
      late:
        modle: Late
  customers: [get]
''');
    expect(problems.map(_line), [4, 5, 8, 9, 11, 13, 14]);
    expect(problems.map((problem) => problem.message), [
      contains('`endpoint` must be text'),
      contains('unknown key `databse`'),
      contains('unknown key `oprations`'),
      contains('`client` must be `true` or `false`'),
      contains('Query `orders.unpaid` must be a mapping'),
      contains('unknown key `modle`'),
      contains('Table `customers` must be a mapping'),
    ]);
  });

  group('a misspelled name', () {
    test('of a key is answered with the key people mean by it', () {
      final problems = _problemsOf('''
appwrite: "2.8"
package: {name: a, output: a}
shapes: {}
tables:
  orders:
    as: {site: uri}
    list: partial
    queries:
      everyOrder: {all: true}
''');
      expect(problems.map((problem) => problem.hint), [
        'It is called `directory`.',
        'It is called `structs`.',
        'It is called `convert`.',
        startsWith('Leave it out'),
        'It is called `allRows`.',
      ]);
    });

    test('of a key is answered with the key that was meant', () {
      final problem = _problemsOf(
        '${_head}tables:\n  orders:\n    querys: {}\n',
      ).single;
      expect(problem.span!.text, 'querys');
      expect(problem.hint, 'Did you mean `queries`?');
    });

    test('of an operation, a set of permissions and a feature too', () {
      expect(
        _problemsOf('${_head}tables: {t: {operations: [gett]}}').single.hint,
        'Did you mean `get`?',
      );
      expect(
        _problemsOf('${_head}tables: {t: {permissions: privat}}').single.hint,
        'Did you mean `private`?',
      );
      expect(
        _problemsOf(
          '${_head}auth: {methods: [anonymous], features: [jtw]}',
        ).single.hint,
        'Did you mean `jwt`?',
      );
    });

    test('that is close to nothing gets no guess', () {
      expect(
        _problemsOf('${_head}tables: {t: {zzzzzz: 1}}').single.hint,
        isNull,
      );
      expect(nearest('ab', ['abc', 'abd']), isNull);
    });
  });

  group('what the schema snapshot does not have', () {
    final snapshot = Snapshot.fromJson(
      File('../../examples/orders/schema.snapshot.json').readAsStringSync(),
    );
    List<Problem> problemsOf(String tables) {
      final spec = Spec.fromYaml('$_head$tables');
      try {
        generate(spec, snapshot);
      } on GenerationException catch (error) {
        return error.problems;
      }
      fail('The package was generated without a problem.');
    }

    test('is reported at the line that names it, for every table', () {
      final problems = problemsOf('''
tables:
  orders:
    relations: {custmer: id}
  customers:
    client: false
    columns: [nmae]
''');
      expect(problems.map(_line), [6, 9]);
      expect(problems.map((problem) => problem.span!.text), [
        'custmer',
        'nmae',
      ]);
      expect(problems.map((problem) => problem.hint), [
        'Did you mean `customer`?',
        'Did you mean `name`?',
      ]);
    });

    test('is reported for every query, at the filter', () {
      final problems = problemsOf('''
tables:
  orders:
    queries:
      unpaid:
        where:
          - isPayd == false
      late:
        where:
          - isPaid == true
        orderBy: [deliverAtt]
  customers:
    client: false
''');
      expect(problems.map((problem) => problem.span!.text), [
        'isPayd == false',
        'deliverAtt',
      ]);
      expect(problems.first.hint, 'Did you mean `isPaid`?');
    });
  });

  test('the problems are printed with the file, the line and the place', () {
    final problems = _problemsOf(
      '${_head}tables:\n  orders:\n    querys: {}\n  customers: 5\n',
    );
    expect(
      renderProblems(problems),
      '''
spec.yaml:6:5: Table `orders`: unknown key `querys`. Known keys: aggregates, client, columns, convert, createWith, enums, files, json, liveQueries, model, operations, permissions, plural, queries, relations, row, streams, where.
  ╷
6 │     querys: {}
  │     ^^^^^^
  ╵
Did you mean `queries`?

spec.yaml:7:14: Table `customers` must be a mapping, but is a number.
  ╷
7 │   customers: 5
  │              ^
  ╵

2 errors.'''
          .trimLeft(),
    );
  });

  group('whatever is written in place of any part of a spec', () {
    // Nothing a person can write into the file may end in anything but a
    // problem of the spec: every node of the example specs is replaced in
    // turn by values of every other shape.
    const replacements = [
      '~',
      '5',
      'true',
      'text',
      '[]',
      '{}',
      '[x]',
      '{x: y}',
    ];

    Iterable<YamlNode> nodesOf(YamlNode node) sync* {
      yield node;
      switch (node) {
        case YamlMap():
          for (final MapEntry(:key, :value) in node.nodes.entries) {
            yield* nodesOf(key as YamlNode);
            yield* nodesOf(value);
          }
        case YamlList():
          for (final item in node.nodes) {
            yield* nodesOf(item);
          }
      }
    }

    for (final example in ['orders', 'catalog', 'blog', 'reports']) {
      test('of the $example example', () {
        final directory = '../../examples/$example';
        final source = File(
          '$directory/appwrite_typed.yaml',
        ).readAsStringSync();
        // A spec may keep its `schema` or `settings` in a file of its own,
        // and a path changed into another value names a file that is not
        // there.
        ProjectSpec read(String source) => ProjectSpec.fromYaml(
          source,
          readFile: (path) {
            final file = File('$directory/${path.value}');
            if (!file.existsSync()) {
              throw GenerationException(
                'There is no file ${file.path}.',
                span: path.span,
              );
            }
            return (source: file.readAsStringSync(), url: file.uri);
          },
        );
        expect(() => read(source), returnsNormally);
        var tried = 0;
        for (final node in nodesOf(loadYamlNode(source))) {
          final span = node.span;
          if (span.length == 0) continue;
          for (final replacement in replacements) {
            final changed = source.replaceRange(
              span.start.offset,
              span.end.offset,
              span.text.endsWith('\n') ? '$replacement\n' : replacement,
            );
            tried++;
            try {
              read(changed);
            } on GenerationException catch (error) {
              expect(error.problems, isNotEmpty);
            }
          }
        }
        expect(tried, greaterThan(100));
      });
    }
  });
}
