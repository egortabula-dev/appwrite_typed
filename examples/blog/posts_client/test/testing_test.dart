import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:posts_client/posts_client.dart';
import 'package:posts_client/testing.dart';

class _MockPostsClient extends Mock implements PostsClient {}

void main() {
  setUpAll(() => registerPostsClientFallbackValues(registerFallbackValue));

  test('a row is made of the fields the test is about', () {
    final post = fakePost(
      title: 'Hello',
      user: Option.of(fakePostUser(name: 'Ann')),
    );

    expect(post.title, 'Hello');
    expect(post.views, 0);
    expect(post.user.map((user) => user.name), const Option.of('Ann'));
  });

  test('two rows made alike are equal, and an id tells them apart', () {
    expect(fakePost(), fakePost());
    expect(fakePost(), isNot(fakePost(id: const PostId('other'))));
  });

  test('a row is one the client could have read', () {
    expect(PostDocument.fromMap(fakePost().toMap()), fakePost());
    expect(PostCardDocument.fromMap(fakePostCard().toMap()), fakePostCard());
    expect(AuthorDocument.fromMap(fakeAuthor().toMap()), fakeAuthor());
  });

  test('a mocked client answers with a page that can be compared', () async {
    final posts = _MockPostsClient();
    when(posts.getPosts).thenReturn(
      TaskEither.right(PartialList.of([fakePost(title: 'Hello')])),
    );

    final page = await posts.getPosts().run();

    expect(
      page,
      Right<GetPostsException, PartialList<PostDocument>>(
        PartialList.of([fakePost(title: 'Hello')]),
      ),
    );
  });

  test('`any` takes the payload, the filters and the column of a call', () {
    final posts = _MockPostsClient();
    when(
      () => posts.createPost(
        payload: any(named: 'payload'),
        postId: any(named: 'postId'),
      ),
    ).thenReturn(TaskEither.right(fakePost()));
    when(
      () => posts.updatePost(
        postId: any(named: 'postId'),
        payload: any(named: 'payload'),
      ),
    ).thenReturn(TaskEither.right(fakePost()));
    when(
      () => posts.getPosts(where: any(named: 'where')),
    ).thenReturn(TaskEither.right(PartialList.of(const [])));
    when(
      () => posts.incrementPost(
        postId: any(named: 'postId'),
        column: any(named: 'column'),
      ),
    ).thenReturn(TaskEither.right(fakePost()));

    posts.createPost(
      payload: const PostCreatePayload(
        title: 'Hello',
        views: 0,
        likes: 0,
        type: PostType.text,
      ),
    );

    final sent = verify(
      () => posts.createPost(payload: captureAny(named: 'payload')),
    ).captured.single;
    expect((sent as PostCreatePayload).title, 'Hello');
  });
}
