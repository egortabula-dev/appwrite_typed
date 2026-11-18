import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/observe.dart';
import 'package:test/test.dart';

String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

const _source = '''
class PostsClient {
  const PostsClient({required this._db});

  final Db _db;

  static TaskEither<E, int> helper() => TaskEither.right(1);

  TaskEither<GetPostException, Post> getPost({required PostId postId}) =>
      TaskEither.tryCatch(() => _db.get(postId.value), GetPostException.fromError);

  TaskEither<E, List<Post>> getPosts({Option<PostId> after = const Option.none()}) =>
      _list(after);

  TaskEither<E, Post> pick(bool first) => switch (first) {
    true => _first(),
    false => _last(),
  };

  Stream<Event> watchPosts() => _db.watch();

  Uri postUrl({required PostId postId}) => Uri.parse('x');

  Stream<Event> get events => _db.watch();

  TaskEither<E, int> _list(Option<PostId> after) => TaskEither.right(1);
}

class StagedPostsClient {
  const StagedPostsClient._(this._db);

  final Db _db;

  TaskEither<E, int> stage() => TaskEither.right(1);
}
''';

void main() {
  final observed = observe(
    _source,
    clients: const {'PostsClient': (kind: 'table', id: 'posts')},
  );
  final squashed = _squashed(observed);

  test('the constructor takes an observer and the class keeps it', () {
    expect(
      squashed,
      contains(
        'constPostsClient({requiredthis._db,'
        'this._observer=constOption.none(),});',
      ),
    );
    expect(observed, contains('final Option<ClientObserver> _observer;'));
  });

  test('a method that takes an id reports the call with that id', () {
    expect(
      squashed,
      contains(
        'GetPostException.fromError).observed(_observer,ClientCall('
        "client:'PostsClient',method:'getPost',"
        "targetKind:CallTargetKind.table,target:'posts',"
        'itemId:Some(postId.value),)',
      ),
    );
  });

  test('an optional id is not taken for the id of the call', () {
    expect(
      squashed,
      contains(
        '_list(after).observed(_observer,constClientCall('
        "client:'PostsClient',method:'getPosts',",
      ),
    );
  });

  test('an expression that is not a call is put in parentheses first', () {
    expect(squashed, contains('=>(switch(first){'));
    expect(squashed, contains('}).observed(_observer,constClientCall('));
  });

  test('a stream is observed like a task', () {
    expect(
      squashed,
      contains(
        "_db.watch().observed(_observer,constClientCall(client:'PostsClient',"
        "method:'watchPosts',",
      ),
    );
  });

  test('getters, statics, private methods and plain values are left '
      'alone', () {
    expect(
      squashed,
      contains("UripostUrl({requiredPostIdpostId})=>Uri.parse('x');"),
    );
    expect(squashed, contains('Stream<Event>getevents=>_db.watch();'));
    expect(
      squashed,
      contains('staticTaskEither<E,int>helper()=>TaskEither.right(1);'),
    );
    expect(
      squashed,
      contains(
        'TaskEither<E,int>_list(Option<PostId>after)=>TaskEither.right(1);',
      ),
    );
  });

  test('a class that is not listed is left alone', () {
    expect(
      squashed,
      contains(
        'classStagedPostsClient{constStagedPostsClient._(this._db);'
        'finalDb_db;TaskEither<E,int>stage()=>TaskEither.right(1);}',
      ),
    );
  });

  test('a method with a block body is a bug of the generator', () {
    expect(
      () => observe(
        'class A { const A({required this.x}); final int x; '
        'TaskEither<E, int> get() { return TaskEither.right(1); } }',
        clients: const {'A': (kind: 'table', id: 'a')},
      ),
      throwsA(
        isA<GenerationException>().having(
          (error) => error.message,
          'message',
          contains('A.get is not a single expression'),
        ),
      ),
    );
  });

  test('source that does not parse is a bug of the generator', () {
    expect(
      () => observe('class {', clients: const {}),
      throwsA(isA<GenerationException>()),
    );
  });
}
