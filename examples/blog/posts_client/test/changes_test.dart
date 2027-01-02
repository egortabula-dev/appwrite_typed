// What `changesTo` puts into the payload of an update.

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:posts_client/posts_client.dart';
import 'package:posts_client/testing.dart';

Option<PostUserDocument> _user(String id, String name) =>
    Some(fakePostUser(id: AuthorId(id), name: name));

void main() {
  final saved = fakePost(
    title: 'Old',
    subtitle: const Some('About'),
    tags: const ['dart'],
    publishedAt: Some(DateTime.utc(2027, 1, 2)),
    user: _user('u1', 'Ann'),
  );

  test('only the columns that differ are written', () {
    final changes = saved.changesTo(
      saved.copyWith(title: 'New', subtitle: const Option<String>.none()),
    );

    expect(
      changes,
      const PostUpdatePayload(title: Some('New'), subtitle: Some(None())),
    );
    expect(changes.toData(), {'title': 'New', 'subtitle': null});
    expect(changes.isEmpty, isFalse);
  });

  test('a row with the same values has nothing to write', () {
    final changes = saved.changesTo(
      saved.copyWith(
        tags: ['dart'],
        publishedAt: Some(DateTime.utc(2027, 1, 2).toLocal()),
      ),
    );

    expect(changes.isEmpty, isTrue);
  });

  test('a related row is written when it is another one', () {
    expect(
      saved.changesTo(saved.copyWith(user: _user('u1', 'Anna'))).isEmpty,
      isTrue,
    );
    expect(
      saved.changesTo(saved.copyWith(user: _user('u2', 'Bob'))).toData(),
      {'user': 'u2'},
    );
  });
}
