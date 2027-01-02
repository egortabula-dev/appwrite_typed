// What a new post with new comments sends.

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:posts_client/posts_client.dart';

void main() {
  const post = PostCreatePayload(
    title: 'Post',
    views: 0,
    likes: 0,
    type: PostType.text,
  );
  const comment = CommentDraft(
    id: Some(CommentId('c2')),
    payload: CommentCreatePayload(text: 'Hi'),
    permissions: Some(['write("user:a")']),
  );

  test('new comments go next to the ids, in the same column', () {
    final data = post
        .copyWith(comments: const [CommentId('c1')], newComments: [comment])
        .toData();

    expect(data, isNot(contains('newComments')));
    expect(data['comments'], [
      'c1',
      {
        'text': 'Hi',
        r'$id': 'c2',
        r'$permissions': ['update("user:a")', 'delete("user:a")'],
      },
    ]);
  });

  test('a comment without an id gets one, and no permissions of its own', () {
    final data = post
        .copyWith(
          newComments: const [
            CommentDraft(payload: CommentCreatePayload(text: 'Hi')),
          ],
        )
        .toData();

    final [Map<String, dynamic> row] = data['comments'] as List<dynamic>;
    expect(row.keys, {'text', r'$id'});
    expect(row[r'$id'], isNotEmpty);
  });

  test('without new comments the columns are sent as before', () {
    expect(post.toData(), post.toMap());
  });

  test('new comments count when payloads are compared and printed', () {
    final withComment = post.copyWith(newComments: [comment]);

    expect(withComment, isNot(post));
    expect(withComment, post.copyWith(newComments: [comment]));
    expect('$withComment', contains('newComments'));
  });

  test('a wrong value of a new comment is found in the post', () {
    final long = post.copyWith(
      title: 'P' * 256,
      newComments: [
        comment,
        const CommentDraft(
          payload: CommentCreatePayload(text: 'Hi', rating: Some(6)),
        ),
      ],
    );

    expect(post.copyWith(newComments: [comment]).invalidValues, isEmpty);
    expect(long.invalidValues, const [
      InvalidValue('title', ValueTooLong(length: 256, maxLength: 255)),
      InvalidValue(
        'comments.rating',
        ValueOutOfRange(min: Some(0), max: Some(5)),
      ),
    ]);
  });
}
