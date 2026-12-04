import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:posts_client/posts_client.dart';
import 'package:posts_client/testing.dart';

class _MockPostsClient extends Mock implements PostsClient {}

void main() {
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
}
