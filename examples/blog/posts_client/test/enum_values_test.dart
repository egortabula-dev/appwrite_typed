// Checks what a read gives for a value of an enum column, with the models as
// they are generated. Needs no server.

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:posts_client/posts_client.dart';

Map<String, dynamic> _post({required Object? type}) => {
  r'$id': 'p1',
  r'$createdAt': '2026-01-01T00:00:00.000+00:00',
  r'$updatedAt': '2026-01-01T00:00:00.000+00:00',
  'title': 'Hello',
  'views': 1,
  'likes': 0,
  'type': type,
};

void main() {
  test('a value the package was generated with is read as its constant', () {
    final post = PostDocument.fromMap(_post(type: 'image'));

    expect(post.type, const KnownValue(PostType.image));
    expect(post.type.known, const Option.of(PostType.image));
    expect(post.type.raw, 'image');
  });

  test('a value added to the server later does not lose the row', () {
    final post = PostDocument.fromMap(_post(type: 'audio'));

    expect(post.type, const UnknownValue<PostType>('audio'));
    expect(post.type.known, const Option<PostType>.none());
    expect(post.type.raw, 'audio');
    expect(post.title, 'Hello');
  });

  test('the model keeps the value it does not know when it is written '
      'back', () {
    final post = PostDocument.fromMap(_post(type: 'audio'));

    expect(post.copyWith(title: 'Changed').toMap()['type'], 'audio');
    expect(post, PostDocument.fromMap(_post(type: 'audio')));
  });

  test('what is not text is still a row that contradicts the schema', () {
    expect(
      () => PostDocument.fromMap(_post(type: 5)),
      throwsA(anything),
    );
  });

  test('a switch over a value names every constant and the unknown', () {
    String label(EnumValue<PostType> type) => switch (type) {
      KnownValue(value: PostType.text) => 'text',
      KnownValue(value: PostType.image) => 'image',
      KnownValue(value: PostType.video) => 'video',
      UnknownValue(:final raw) => 'newer: $raw',
    };

    expect(label(PostDocument.fromMap(_post(type: 'video')).type), 'video');
    expect(
      label(PostDocument.fromMap(_post(type: 'audio')).type),
      'newer: audio',
    );
  });

  test('a row read through a relationship keeps a value it does not know', () {
    final post = PostDocument.fromMap({
      ..._post(type: 'text'),
      'user': {r'$id': 'u1', 'name': 'Ann', 'gender': 'nonbinary'},
    });

    expect(
      post.user.map((user) => user.gender),
      const Option.of(UnknownValue<AuthorGender>('nonbinary')),
    );
  });

  test('a realtime event carries the value the same way', () {
    final post = PostEventDocument.fromMap(_post(type: 'audio'));

    expect(post.type, const UnknownValue<PostType>('audio'));
  });

  test('a write takes the enum itself and sends its value', () {
    const created = PostCreatePayload(
      title: 'Hello',
      views: 0,
      likes: 0,
      type: PostType.video,
    );
    const updated = PostUpdatePayload(type: Option.of(PostType.image));

    expect(created.toData()['type'], 'video');
    expect(updated.toData(), {'type': 'image'});
  });
}
