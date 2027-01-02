import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

/// comments -post-> posts -author-> authors -company-> companies
/// -country-> countries; `posts.comments` is the other side of
/// `comments.post`.
const _snapshot = r'''
{"appwrite": "2.8",
 "tables": [
  {"$id": "countries", "columns": [
    {"key": "name", "type": "varchar", "size": 64, "required": true}
  ]},
  {"$id": "companies", "columns": [
    {"key": "title", "type": "varchar", "size": 64, "required": true},
    {"key": "country", "type": "relationship", "relatedTable": "countries",
     "relationType": "manyToOne", "side": "parent"}
  ]},
  {"$id": "authors", "columns": [
    {"key": "name", "type": "varchar", "size": 64, "required": true},
    {"key": "rank", "type": "string", "format": "enum",
     "elements": ["junior", "senior"], "required": false},
    {"key": "company", "type": "relationship", "relatedTable": "companies",
     "relationType": "manyToOne", "side": "parent"}
  ]},
  {"$id": "posts", "columns": [
    {"key": "title", "type": "varchar", "size": 64, "required": true},
    {"key": "author", "type": "relationship", "relatedTable": "authors",
     "relationType": "manyToOne", "side": "parent"},
    {"key": "comments", "type": "relationship", "relatedTable": "comments",
     "relationType": "manyToOne", "side": "child", "twoWay": true,
     "twoWayKey": "post"}
  ]},
  {"$id": "comments", "columns": [
    {"key": "text", "type": "varchar", "size": 64, "required": true},
    {"key": "n", "type": "integer", "required": false},
    {"key": "post", "type": "relationship", "relatedTable": "posts",
     "relationType": "manyToOne", "side": "parent", "twoWay": true,
     "twoWayKey": "comments"},
    {"key": "author", "type": "relationship", "relatedTable": "authors",
     "relationType": "manyToOne", "side": "parent"}
  ]}
 ],
 "indexes": {}}''';

const _others = '''
  authors:
    client: false
  companies:
    client: false
  countries:
    client: false
  comments:
    client: false
''';

Map<String, String> _generate(String posts, {String others = _others}) =>
    generate(
      Spec.fromYaml(
        'appwrite: "2.8"\npackage: {name: blog_client}\ntesting: true\n'
        'tables:\n'
        '  posts:\n$posts\n$others',
      ),
      Snapshot.fromJson(_snapshot),
    );

/// [source] without whitespace and trailing commas.
String _squashed(String source) => source
    .replaceAll(RegExp(r'\s+'), '')
    .replaceAll(',)', ')')
    .replaceAll(',]', ']');

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (e) => [e.message, ...e.problems.map((p) => p.message)].join('\n'),
    'message',
    contains(fragment),
  ),
);

const _feed = r'''
    operations: [get, list]
    queries:
      getFeed:
        model: PostFeed
        columns: [title, author, comments]
        where: [title startsWith $prefix]
        relations:
          author:
            columns: [name]
            relations:
              company: [title]
          comments:
            columns: [text]
            relations: {author: id}
            where: [n > $min, text != 'hidden']
            orderBy: [n: desc]
            limit: 3
      getOneFeed:
        by: $id
        model: PostFeed
        columns: [title, author, comments]
        relations:
          author:
            columns: [name]
            relations:
              company: [title]
          comments:
            columns: [text]
            relations: {author: id}
            where: [n >= $least]
            limit: 3
      getCard:
        by: $id
        model: PostCard
        columns: [title, author]
        relations:
          author:
            columns: [name]
            relations:
              company: id
''';

void main() {
  group('a relationship loaded two levels deep', () {
    late Map<String, String> files;
    setUpAll(() => files = _generate(_feed));
    String file(String path) =>
        _squashed(files[path] ?? fail('no $path among ${files.keys}'));
    String model(String name) => file('lib/src/models/$name.dart');

    test('selects each level on its path, the columns the spec lists', () {
      expect(
        file('lib/src/posts_client.dart'),
        contains(
          "static const _postFeedSelect = ['title', 'author.name', "
                  "'author.company.title', 'comments.text', "
                  r"r'comments.author.$id'];"
              .replaceAll(RegExp(r'\s+'), '')
              .replaceAll(',]', ']'),
        ),
      );
    });

    test('a level that reads no column of its own asks for its id', () {
      expect(
        file('lib/src/posts_client.dart'),
        contains(
          r"_postCardSelect=['title','author.name',r'author.company.$id']",
        ),
      );
    });

    test('loads the dates of the server when they are listed', () {
      final files = _generate(r'''
    operations: [get, list]
    relations:
      author: {columns: [$updatedAt, name, $createdAt], relations: {company: [$createdAt]}}
      comments: {columns: [$id], relations: {author: id}}
''');
      String file(String path) => _squashed(files[path]!);

      expect(
        file('lib/src/posts_client.dart'),
        contains(
          r"'*','author.name',r'author.$createdAt',r'author.$updatedAt',"
          r"r'author.company.$createdAt',r'comments.$id',"
          r"r'comments.author.$id'",
        ),
      );
      expect(
        file('lib/src/models/post_author_document.dart'),
        allOf(
          contains(
            'requiredthis.id,requiredthis.createdAt,requiredthis.updatedAt,'
            'requiredthis.name,',
          ),
          contains(
            r"@MappableField(key:r'$createdAt')finalDateTimecreatedAt;",
          ),
          contains(
            r"@MappableField(key:r'$updatedAt')finalDateTimeupdatedAt;",
          ),
        ),
      );
      expect(
        file('lib/src/models/post_author_company_document.dart'),
        allOf(contains('createdAt;'), isNot(contains('updatedAt;'))),
      );
      expect(
        file('lib/testing.dart'),
        contains(
          'fakePostAuthorCompany({CompanyIdid=constCompanyId('
          "'company'),DateTime?createdAt,})",
        ),
      );
    });

    test('a map without columns is told to read the id only', () {
      List<String> notes(String author) => [
        for (final note in ProjectSpec.fromYaml(
          'appwrite: "2.8"\npackage: {name: blog_client}\n'
          'tables:\n'
          '  posts:\n'
          '    relations:\n'
          '      author: $author\n$_others',
        ).notes)
          note.message,
      ];

      expect(
        notes('{relations: {company: [title]}}').single,
        allOf(contains('`posts.author` has no `columns`'), contains('only')),
      );
      expect(
        notes(r'{columns: [$id], relations: {company: [title]}}'),
        isEmpty,
      );
    });

    test('gives each level a model of its own', () {
      expect(
        model('post_feed_author_document'),
        allOf(
          contains('classPostFeedAuthorDocument'),
          contains('finalStringname;'),
          contains('finalOption<PostFeedAuthorCompanyDocument>company;'),
          contains('loadsinto///`PostFeedDocument`'),
        ),
      );
      expect(
        model('post_feed_author_company_document'),
        allOf(
          contains('classPostFeedAuthorCompanyDocument'),
          contains('finalCompanyIdid;'),
          contains('finalStringtitle;'),
          contains('`posts.author.company`'),
          contains('`PostFeedAuthorDocument`'),
        ),
      );
      expect(
        model('post_feed_comments_document'),
        allOf(
          contains('finalStringtext;'),
          contains('@MappableField(hook:RelatedIdHook())'),
          contains('finalOption<AuthorId>author;'),
        ),
      );
      expect(
        model('post_feed_document'),
        contains('finalList<PostFeedCommentsDocument>comments;'),
      );
    });

    test('narrows the related rows in a list, with parameters of the '
        'method', () {
      final client = file('lib/src/posts_client.dart');

      expect(
        client,
        allOf(
          contains('requiredStringprefix,requiredintmin,'),
          contains(
            'related:[PostFields.comments.rows(where:[CommentFields.n'
            ".greaterThan(min),CommentFields.text.notEqual('hidden')],"
            'orderBy:[CommentFields.n.desc],limit:constSome(3))]',
          ),
        ),
      );
    });

    test('reads one row by its id through a list when it narrows related '
        'rows, and with getRow otherwise', () {
      final client = files['lib/src/posts_client.dart']!;
      final one = client.substring(
        client.indexOf('getOneFeed({'),
        client.indexOf('getCard({'),
      );
      final card = client.substring(client.indexOf('getCard({'));

      expect(
        _squashed(one),
        allOf(
          contains('_tablesDB.listRows('),
          contains('requiredPostIdpostId,requiredintleast,'),
          contains('where:[PostFields.id.equal(postId)]'),
          contains('limit:constOption.of(1)'),
          contains(
            'related:[PostFields.comments.rows(where:[CommentFields.n'
            '.greaterThanEqual(least)],limit:constSome(3))]',
          ),
          contains('constGetPostNotFound()'),
        ),
      );
      expect(card, contains('_tablesDB.getRow('));
    });

    test('a fake for each level', () {
      expect(
        file('lib/testing.dart'),
        allOf(
          contains('PostFeedAuthorCompanyDocumentfakePostFeedAuthorCompany('),
          contains(
            'Option<PostFeedAuthorCompanyDocument>company=constOption'
            '.none()',
          ),
        ),
      );
    });
  });

  test('`all` reads the row model of the related table, with what it '
      'loads itself', () {
    final files = _generate(
      '    operations: [get]\n    relations:\n      author: all\n',
      others: _others.replaceFirst(
        '  authors:\n    client: false\n',
        '  authors:\n    operations: [get]\n    relations:\n'
            '      company: [title]\n',
      ),
    );

    expect(
      _squashed(files['lib/src/posts_client.dart']!),
      contains("_select=['*','author.*','author.company.title']"),
    );
  });

  test('narrows by a column of the row a related row links to, and by a '
      'parameter that may be left out', () {
    final files = _generate(r'''
    operations: [get, list]
    queries:
      getFeed:
        model: PostFeed
        columns: [title, comments]
        relations:
          comments:
            columns: [text]
            where: [author.name == $who, n > $?min, author isNotNull]
''');

    expect(
      _squashed(files['lib/src/posts_client.dart']!),
      allOf(
        contains('requiredStringwho,Option<int>min=constOption.none(),'),
        contains(
          'PostFields.comments.rows(where:[CommentFields.author.where('
          'AuthorFields.name.equal(who)),if(mincaseSome(value:finalmin))'
          'CommentFields.n.greaterThan(min),CommentFields.author.isNotNull()])',
        ),
      ),
    );
  });

  group('is refused', () {
    void refused(String fragment, String posts, {String others = _others}) =>
        expect(() => _generate(posts, others: others), _fails(fragment));

    String slice(String relations) =>
        '''
    operations: [get, list]
    queries:
      getFeed:
        model: PostFeed
        columns: [title, author, comments]
        relations:
$relations
''';

    test('a map that reads nothing', () {
      refused(
        'say what to read: `columns`, `relations` or both',
        slice('          author: {limit: 2}'),
      );
    });

    test('relations under `all` or `id`', () {
      refused(
        'neither takes `relations`',
        slice('          author: {columns: all, relations: {company: id}}'),
      );
    });

    test('a third level', () {
      refused(
        'what is under `relations` here would be the third',
        slice(
          '          author:\n            relations:\n'
          '              company:\n                columns: [title]\n'
          '                relations: {country: id}',
        ),
      );
    });

    test('a relationship among the columns', () {
      refused(
        '`company` is itself a relationship. Write the relationship as a map',
        slice('          author: [name, company]'),
      );
    });

    test('a relationship the related table does not have', () {
      refused(
        'table `authors` has no relationship `firm`',
        slice('          author: {relations: {firm: id}}'),
      );
    });

    test('a relationship back to the row it is read from', () {
      refused(
        '`posts.comments.post` leads back to the row it is read from',
        slice('          comments: {relations: {post: [title]}}'),
      );
    });

    test('`all` that would reach the third level', () {
      refused(
        'would be the third level of related rows',
        slice('          author: {relations: {company: all}}'),
        others: _others.replaceFirst(
          '  companies:\n    client: false\n',
          '  companies:\n    client: false\n    relations:\n'
              '      country: [name]\n',
        ),
      );
    });

    test('narrowing below the first level', () {
      refused(
        'work on a relationship of the row being read only',
        slice(
          '          author:\n            relations:\n'
          '              company: {columns: [title], limit: 1}',
        ),
      );
    });

    test('narrowing in the row model of the table', () {
      refused(
        'belong to a named query',
        '    operations: [get]\n    relations:\n'
            '      comments: {columns: [text], limit: 3}\n',
      );
    });

    test('narrowing a relationship to one row', () {
      refused(
        'holds one row at most',
        slice("          author: {columns: [name], where: [name == 'x']}"),
      );
    });

    test('a filter two relationships away, or a search', () {
      refused(
        'filters by a column two relationships away',
        slice(
          '          comments:\n            columns: [text]\n'
          "            where: [author.company.title == 'x']",
        ),
      );
      refused(
        'no full-text search inside the related rows',
        slice(
          "          comments: {columns: [text], where: [text search 'x']}",
        ),
      );
    });

    test('a filter through a relationship inside a group', () {
      refused(
        'which the server does not accept inside `or`',
        slice(
          '          comments:\n            columns: [text]\n'
          "            where: [{or: [n > 1, author.name == 'x']}]",
        ),
      );
    });

    test('a parameter named as one the method takes anyway', () {
      refused(
        r'parameter `$limit` has the name of a parameter the method takes',
        slice(r'          comments: {columns: [text], where: [n > $limit]}'),
      );
      refused(
        r'parameter `$postId` has the name of a parameter the method takes',
        r'''
    operations: [get, list]
    queries:
      getOne:
        by: $id
        model: PostFeed
        columns: [title, comments]
        relations:
          comments: {columns: [text], where: [n > $postId]}
''',
      );
    });

    test('a random order', () {
      refused(
        'cannot be sorted at `random`',
        slice('          comments: {columns: [text], orderBy: [random]}'),
      );
    });

    test('a limit that is not above zero', () {
      refused(
        '`limit` is a whole number above zero',
        slice('          comments: {columns: [text], limit: 0}'),
      );
    });

    test('two models of one name', () {
      refused(
        'has the name of the model of',
        '''
    operations: [get, list]
    queries:
      getFeed:
        model: PostFeed
        columns: [title, author]
        relations:
          author: [name]
      getAuthor:
        model: PostFeedAuthor
        columns: [title]
''',
      );
    });
  });
}
