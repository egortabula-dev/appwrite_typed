import 'dart:convert';

import 'package:appwrite_typed_core/src/account.dart';
import 'package:crypto/crypto.dart';

/// The id of a subscriber: the link between one target and one topic.
///
/// The server keeps the ids of all the subscribers of a project together,
/// whatever topic they are on, and removing a subscription takes this id and
/// nothing else. So that an application has nothing to keep, the id is made
/// of the topic and the target: see [SubscriberId.of].
extension type const SubscriberId(String value) implements Object {
  /// The id of the subscriber that links the target [targetId] to the topic
  /// [topicId]: always the same for the same two, and different for any
  /// other two.
  ///
  /// It is what `TopicSubscriptions.subscribe` creates the subscriber with
  /// and what `TopicSubscriptions.unsubscribe` removes it by.
  factory SubscriberId.of(String topicId, TargetId targetId) {
    // The server takes an id of 36 letters, digits, dots, hyphens and
    // underscores at most. A hash of the two ids fits whatever they are; the
    // zero byte between them cannot be part of either.
    final hash = sha256.convert(utf8.encode('$topicId\u0000${targetId.value}'));
    return SubscriberId('s${hash.toString().substring(0, 35)}');
  }
}
