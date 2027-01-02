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

  TaskEither<EException, Post> pick(bool first) => switch (first) {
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
    clients: const {
      'PostsClient': ObservedTarget(
        kind: 'table',
        id: 'posts',
        untimed: {'getPosts'},
        transfers: {'pick'},
      ),
    },
  );
  final squashed = _squashed(observed);

  test('the constructor takes an observer and the class keeps it', () {
    expect(
      squashed,
      contains(
        'constPostsClient({requiredthis._db,'
        'this._observer=constOption.none(),'
        'this._timeout=constSome(defaultCallTimeout),'
        'this._transferTimeout=constOption.none(),});',
      ),
    );
    expect(observed, contains('final Option<ClientObserver> _observer;'));
  });

  test('a method that takes an id reports the call with that id', () {
    expect(
      squashed,
      contains(
        'GetPostException.fromError)'
        '.timedOut(_timeout,GetPostTimedOut.new,)'
        '.observed(_observer,ClientCall('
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
    expect(
      squashed,
      contains(
        '}).timedOut(_transferTimeout,ETimedOut.new,)'
        '.observed(_observer,constClientCall(',
      ),
    );
  });

  test('the fields for the limits are declared', () {
    expect(observed, contains('final Option<Duration> _timeout;'));
    expect(observed, contains('final Option<Duration> _transferTimeout;'));
  });

  test('an untimed method and a stream get no limit', () {
    expect(squashed, contains('_list(after).observed('));
    expect(squashed, contains('_db.watch().observed('));
  });

  test('a client without transfers has no limit for them', () {
    final plain = observe(
      _source,
      clients: const {
        'PostsClient': ObservedTarget(
          kind: 'table',
          id: 'posts',
        ),
      },
    );

    expect(plain, isNot(contains('_transferTimeout')));
    expect(plain, contains('this._timeout = const Some(defaultCallTimeout),'));
  });

  group('a client that reads', () {
    final repeated = _squashed(
      observe(
        '''
class PostsClient {
  const PostsClient({required this._db});

  TaskEither<GetPostException, Post> getPost() => _get();

  TaskEither<DeletePostException, Unit> deletePost() => _delete();

  TaskEither<GetPostsException, List<Post>> everyPost() => everyRow(
    (cursor) => _list(cursor).timedOut(_timeout, GetPostsTimedOut.new),
  );
}
''',
        clients: const {
          'PostsClient': ObservedTarget(
            kind: 'table',
            id: 'posts',
            untimed: {'everyPost'},
            reads: {'GetPost', 'GetPosts'},
          ),
        },
      ),
    );
    String call(String method) =>
        "constClientCall(client:'PostsClient',method:'$method',"
        "targetKind:CallTargetKind.table,target:'posts',)";

    test('takes a policy that is off unless it is given', () {
      expect(repeated, contains('this._retry=constOption.none(),});'));
      expect(repeated, contains('finalOption<RetryPolicy>_retry;'));
    });

    test('repeats a read inside its limit', () {
      expect(
        repeated,
        contains(
          '_get().retried(_retry,_observer,${call('getPost')},'
          'within:_timeout,).timedOut(_timeout,GetPostTimedOut.new,)'
          '.observed(',
        ),
      );
    });

    test('never repeats a write', () {
      expect(repeated, contains('_delete().timedOut('));
    });

    test('repeats each page of many on its own, and not the walk', () {
      expect(
        repeated,
        contains(
          '_list(cursor).retried(_retry,_observer,${call('everyPost')},'
          'within:_timeout,).timedOut(_timeout,GetPostsTimedOut.new),)'
          '.observed(',
        ),
      );
    });
  });

  test('a client that reads nothing takes no policy', () {
    final writer = observe(
      _source,
      clients: const {
        'PostsClient': ObservedTarget(
          kind: 'table',
          id: 'posts',
          reads: {'GetOther'},
        ),
      },
    );

    expect(writer, isNot(contains('_retry')));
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
        clients: const {
          'A': ObservedTarget(
            kind: 'table',
            id: 'a',
          ),
        },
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

  group('a client whose calls all send files', () {
    const source = '''
class ImagesClient {
  const ImagesClient({required this._storage});

  final Storage _storage;

  TaskEither<UploadFileException, File> uploadImage(String path) =>
      _upload(path);
}
''';
    String write({bool publicNamed = false}) => observe(
      source,
      publicNamed: publicNamed,
      clients: const {
        'ImagesClient': ObservedTarget(
          kind: 'bucket',
          id: 'images',
          transfers: {'uploadImage'},
        ),
      },
    );

    test('keeps no field for the limit no call takes', () {
      for (final isPublic in [false, true]) {
        final client = write(publicNamed: isPublic);

        expect(client, isNot(contains(RegExp(r'\b_timeout\b'))));
        expect(client, contains('Option<Duration> _transferTimeout;'));
      }
    });

    test('still takes the parameter, as every client does', () {
      for (final isPublic in [false, true]) {
        expect(
          write(publicNamed: isPublic),
          contains('Option<Duration> timeout = const Some(defaultCallTimeout)'),
        );
      }
    });
  });

  group('with public named parameters, as Dart 3.8 needs', () {
    String observed(String constructor) => _squashed(
      observe(
        '''
class PostsClient {
  $constructor

  TaskEither<GetPostException, Post> getPost() => TaskEither.right(Post());
  TaskEither<E, File> sendPost() => TaskEither.right(File());
}
''',
        clients: const {
          'PostsClient': ObservedTarget(
            kind: 'table',
            id: 'posts',
            transfers: {'sendPost'},
            reads: {'GetPost'},
          ),
        },
        publicNamed: true,
      ),
    );

    test('sets the fields in a new initializer list', () {
      expect(
        observed('const PostsClient({required Db db});'),
        contains(
          'constPostsClient({requiredDbdb,'
          'Option<ClientObserver>observer=constOption.none(),'
          'Option<Duration>timeout=constSome(defaultCallTimeout),'
          'Option<Duration>transferTimeout=constOption.none(),'
          'Option<RetryPolicy>retry=constOption.none(),})'
          ':_observer=observer,_timeout=timeout,'
          '_transferTimeout=transferTimeout,_retry=retry;',
        ),
      );
    });

    test('sets them after the initializers the constructor has', () {
      expect(
        observed('const PostsClient({required Db db}) : _db = db;'),
        contains(
          ':_db=db,_observer=observer,_timeout=timeout,'
          '_transferTimeout=transferTimeout,_retry=retry;',
        ),
      );
    });
  });
}
