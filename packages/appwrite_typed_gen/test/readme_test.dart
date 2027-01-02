import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/preview.dart';
import 'package:appwrite_typed_gen/src/readme.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The generated README of a package of the examples.
String _example(String path) =>
    File('../../examples/$path/README.md').readAsStringSync();

/// The part of [readme] under [heading], up to the next heading.
String _under(String readme, String heading) {
  final lines = const LineSplitter().convert(readme);
  final start = lines.indexOf(heading);
  expect(start, isNonNegative, reason: 'no `$heading`');
  return lines
      .skip(start + 1)
      .takeWhile((line) => !line.startsWith('#'))
      .join('\n');
}

void main() {
  group('withSection', () {
    String? put(String readme) => withSection(readme, 'new', path: 'README.md');

    test('replaces what is between the marks and keeps the rest', () {
      expect(
        put(
          '# Mine\n\n<!-- awgen:begin -->\nold\n<!-- awgen:end -->\n\n'
          'Below  \n',
        ),
        '# Mine\n\n$readmeBegin\n\nnew\n\n$readmeEnd\n\nBelow  \n',
      );
    });

    test('changes nothing the second time', () {
      final once = put('a\n<!-- awgen:begin -->\n<!-- awgen:end -->\nb')!;
      expect(put(once), once);
    });

    test('leaves a README without the marks alone', () {
      expect(put('# Mine\n'), isNull);
      expect(put('Write `<!-- awgen:begin -->` to have the API.\n'), isNull);
    });

    test('fails when the marks are not one pair', () {
      for (final readme in [
        '<!-- awgen:begin -->\nmine',
        'mine\n<!-- awgen:end -->',
        '<!-- awgen:end -->\nmine\n<!-- awgen:begin -->',
        '<!-- awgen:begin -->\n<!-- awgen:begin -->\n<!-- awgen:end -->',
      ]) {
        expect(
          () => put(readme),
          throwsA(
            isA<GenerationException>().having(
              (error) => '$error',
              'message',
              allOf(contains('README.md'), contains('awgen:end')),
            ),
          ),
          reason: readme,
        );
      }
    });
  });

  group('on the disk', () {
    late Directory directory;
    late String output;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('awgen_readme_test');
      output = p.join(directory.path, 'orders_client');
      for (final name in ['appwrite_typed.yaml', 'schema.snapshot.json']) {
        File(
          '../../examples/orders/$name',
        ).copySync(p.join(directory.path, name));
      }
    });

    tearDown(() => directory.deleteSync(recursive: true));

    File readme([String name = 'README.md']) => File(p.join(output, name));

    void run() => generateToDisk(p.join(directory.path, 'appwrite_typed.yaml'));

    List<String> changed() {
      final package = generateProject(
        p.join(directory.path, 'appwrite_typed.yaml'),
      )[output]!;
      return [
        for (final change in changesOf(
          output,
          package.files,
          scaffold: package.scaffold,
        ))
          change.path,
      ];
    }

    test('a new package gets one, and the next run has nothing to do', () {
      run();
      expect(readme().readAsStringSync(), startsWith('# orders_client\n\n'));
      expect(changed(), isEmpty);
    });

    test('what is written around the marks stays', () {
      run();
      final generated = readme().readAsStringSync();
      readme().writeAsStringSync('Mine above.\n\n${generated}Mine below.\n');
      expect(changed(), isEmpty);

      readme().writeAsStringSync(
        readme().readAsStringSync().replaceFirst('## Models', '## Old'),
      );
      expect(changed(), ['README.md']);
      run();
      expect(
        readme().readAsStringSync(),
        'Mine above.\n\n${generated}Mine below.\n',
      );
    });

    test('one written by hand is neither changed nor reported', () {
      for (final bytes in [
        utf8.encode('# My orders\n'),
        [0xff, 0xfe, 0x00],
      ]) {
        readme('readme.md')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes);
        run();
        expect(readme('readme.md').readAsBytesSync(), bytes);
        expect(
          [
            for (final file in Directory(output).listSync())
              p.basename(file.path).toLowerCase(),
          ].where((name) => name == 'readme.md'),
          hasLength(1),
        );
        expect(changed(), isEmpty);
      }
    });
  });

  group('the README of a client', () {
    test('has every method of a client with its signature and its doc', () {
      final readme = _example('blog/posts_client');
      final source = File(
        '../../examples/blog/posts_client/lib/src/posts_client.dart',
      ).readAsStringSync();
      for (final name in ['getPost', 'searchPosts', 'watchPosts', 'staged']) {
        expect(source, contains(name));
        expect(readme, contains('### PostsClient.$name\n'));
      }
      expect(
        _under(readme, '### PostsClient.getPost'),
        allOf(
          contains('Reads the post with `postId`.'),
          contains('TaskEither<GetPostException, PostDocument> getPost({'),
        ),
      );
      expect(readme, isNot(contains('_getPosts')));
    });

    test('tells the filters, the order and the joins of a query', () {
      final readme = _example('blog/posts_client');
      expect(
        _under(readme, '### PostsClient.getLikedOrViewedPosts'),
        allOf(
          contains(
            r'- Only where (`likes >= $minLikes` or (`views >= $minViews` '
            r'and `type == $type`)).',
          ),
          contains('- Order: `views desc`.'),
        ),
      );
      expect(
        readme,
        contains(r'- Joins `users` as `author` (inner) on `user == $id`.'),
      );
    });

    test('tells what an aggregate computes', () {
      expect(
        _under(
          _example('blog/users_client'),
          '### UsersClient.countUsersByGender',
        ),
        allOf(
          contains('- Computes: `count: count(*)`, `averageAge: avg(age)`.'),
          contains('- Groups by: `gender`.'),
          contains(r'- Only the groups where `count >= $minCount`.'),
        ),
      );
    });

    test('tells the filter and the permissions of a table', () {
      expect(
        _under(_example('catalog/products_client'), '## ProductsClient'),
        contains('`is_active == true` and `released_at isNotNull`'),
      );
      expect(
        _under(_example('orders/orders_client'), '## OrdersClient'),
        contains('`RowPermissions.usersRead(ownerId: ownerId)`'),
      );
    });

    test('has the columns of the models and the variants of the failures', () {
      final readme = _example('blog/posts_client');
      expect(
        _under(readme, '### PostPreviewDocument'),
        contains('| `title` | `String` | `title` — varchar(255), required. |'),
      );
      expect(
        readme,
        contains('- `PostType`: `text`, `image`, `video`.'),
      );
      expect(
        _under(readme, '## Failures'),
        allOf(
          contains('the variants `NoConnection`, `TimedOut`'),
          contains(
            '| `DeletePostException` | `PostsClient.deletePost` | '
            '`NotFound`, `Restricted` |',
          ),
        ),
      );
    });

    test('tells the filters and the order of a live list', () {
      expect(
        _under(
          _example('blog/posts_client'),
          '### PostsClient.livePinnedPosts',
        ),
        allOf(
          contains('LiveRows<PostDocument> livePinnedPosts({'),
          contains(r'- Only where `isPinned == true` and `type == $?type`.'),
          contains(r'- Order: `$createdAt desc`.'),
        ),
      );
    });

    test('tells of values checked before a write', () {
      const told = '`InvalidValue` of a write: a value breaks a limit';
      expect(_example('blog/posts_client'), contains(told));
      expect(_example('leads/leads_client'), isNot(contains(told)));
    });

    test('has the folders of a bucket, how an upload goes on and the '
        'failures of the runtime', () {
      final readme = _example('blog/posts_client');
      expect(
        readme,
        contains('- `PostImageFolder`: `root`, `covers`, `coversDrafts`.'),
      );
      expect(
        _under(readme, '### PostImagesClient.uploadPostImage'),
        allOf(
          contains('Option<PostImageFolder> folder'),
          contains('`fileId` of the failure'),
        ),
      );
      expect(_under(readme, '## Failures'), contains('`UploadFileException`'));
    });

    test('does not name the version of the generator', () {
      expect(_example('blog/posts_client'), isNot(contains(generatorVersion)));
    });
  });

  group('the README of a function', () {
    test('has its routes, what starts it and its environment', () {
      final readme = _example('reports/reports_function');
      expect(
        _under(readme, '## Routes'),
        allOf(
          contains(r'| `getReport` | `GET /reports/$reportId` |'),
          contains('429 `QuotaExceeded` with `Quota`'),
          contains('query `page-size`: `int`, `20` by default'),
        ),
      );
      expect(
        _under(readme, '## What else starts it'),
        contains('`report_views`: `create`'),
      );
      expect(
        _under(readme, '## Environment'),
        contains('| `REPORTS_REGION` | `env.reportsRegion` |'),
      );
      expect(readme, contains('## ReportViewsClient\n'));
    });
  });

  test('a doc of the spec cannot end the part of the generator', () {
    final directory = Directory.systemTemp.createTempSync('awgen_readme_test');
    addTearDown(() => directory.deleteSync(recursive: true));
    final spec = File(p.join(directory.path, 'appwrite_typed.yaml'))
      ..writeAsStringSync('''
appwrite: "2.8"
package:
  name: calls_client
  description: "<!-- awgen:end -->"
functions:
  calls:
    routes:
      call: {path: /, doc: "<!-- awgen:end -->"}
''');
    final files = generateProject(
      spec.path,
    )[p.join(directory.path, 'calls_client')]!.files;
    expect(
      const LineSplitter()
          .convert(files['README.md']!)
          .where((line) => line.trim() == readmeEnd),
      hasLength(1),
    );
  });
}
