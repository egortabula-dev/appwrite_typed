import 'dart:async';
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/push_exceptions.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';

/// A push that came over the connection of a [PushClient].
@immutable
final class ReceivedPush {
  /// Creates a [ReceivedPush].
  const ReceivedPush({
    required this.topic,
    required this.payload,
    this.messageId = const Option.none(),
    this.notification = const {},
    this.data = const {},
    this.isHighPriority = false,
  });

  /// Reads the [payload] that came on [topic].
  ///
  /// Never fails: what Appwrite Messaging did not write has no id, no
  /// notification and no data, and is all in [ReceivedPush.payload].
  factory ReceivedPush.of({required String topic, required String payload}) {
    final message = _decoded(payload);
    return ReceivedPush(
      topic: topic,
      payload: payload,
      messageId: _text(message['messageId']),
      notification: _map(message['notification']),
      data: _map(message['data']),
      isHighPriority: message['priority'] == 'high',
    );
  }

  static Map<String, Object?> _decoded(String payload) {
    try {
      return _map(jsonDecode(payload));
    } on FormatException {
      return const {};
    }
  }

  /// The server writes an empty map as an empty list.
  static Map<String, Object?> _map(Object? value) =>
      value is Map<String, Object?> ? Map.unmodifiable(value) : const {};

  static Option<String> _text(Object? value) =>
      value is String && value.isNotEmpty
      ? Option.of(value)
      : const Option.none();

  /// The topic the push came on: `users/<user id>` for one sent to the user,
  /// the id of the topic for one sent to a topic.
  final String topic;

  /// The payload as it came, JSON when Appwrite Messaging sent it.
  final String payload;

  /// The id of the message in Appwrite Messaging. The broker may deliver a
  /// push again after a lost connection: the id tells the copies.
  final Option<String> messageId;

  /// What the push shows, as the server wrote it: `title`, `body`, and those
  /// of `image`, `icon`, `color`, `sound`, `tag`, `badge`, `action` that
  /// were set.
  final Map<String, Object?> notification;

  /// What the push carries for the app. `PushData.fromData` of the spec's
  /// `push` reads it.
  final Map<String, Object?> data;

  /// Whether the push was sent with high priority.
  final bool isHighPriority;

  /// The title, when the push has one.
  Option<String> get title => _text(notification['title']);

  /// The body, when the push has one.
  Option<String> get body => _text(notification['body']);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReceivedPush && topic == other.topic && payload == other.payload;

  @override
  int get hashCode => Object.hash(topic, payload);

  @override
  String toString() => 'ReceivedPush(topic: $topic, messageId: $messageId)';
}

/// A subscription made by a [PushClient].
class PushFeed {
  const PushFeed._(this._subscription);

  final PushSubscription _subscription;

  /// Stops receiving. The connection closes with the last subscription.
  void unsubscribe() => _subscription.unsubscribe();

  /// Changes the settings given, and leaves the others. They mean the same
  /// as in [PushClient.forMe].
  void update({
    Option<bool> background = const Option.none(),
    Option<String> title = const Option.none(),
    Option<bool> retry = const Option.none(),
    Option<bool> notifyInForeground = const Option.none(),
  }) => _subscription.update(
    background: background.toNullable(),
    title: title.toNullable(),
    retry: retry.toNullable(),
    notifyInForeground: notifyInForeground.toNullable(),
  );
}

/// What happened to the connection of a [PushClient].
sealed class PushConnectionEvent {
  const PushConnectionEvent();
}

/// The connection opened.
final class PushConnected extends PushConnectionEvent {
  /// Creates a [PushConnected].
  const PushConnected();

  @override
  String toString() => 'PushConnected()';
}

/// The connection closed: it was lost, or the last subscription ended.
final class PushDisconnected extends PushConnectionEvent {
  /// Creates a [PushDisconnected].
  const PushDisconnected();

  @override
  String toString() => 'PushDisconnected()';
}

/// Something failed: a connection, a reconnection, a subscription, or the
/// delivery in the background.
final class PushConnectionFailed extends PushConnectionEvent {
  /// Creates a [PushConnectionFailed].
  const PushConnectionFailed(this.failure);

  /// What failed. A failure a call of [PushClient] returned is here too.
  final ReceivePushException failure;

  @override
  String toString() => 'PushConnectionFailed($failure)';
}

/// Receives the pushes of Appwrite itself, over a connection of its own to
/// the MQTT broker of the server, with no FCM or APNs. From Appwrite 2.8.
///
/// Three things must be in place:
///
/// * the address of the broker, set on the client of the SDK:
///   `client.setPushEndpoint('mqtts://appwrite.example.com:8883')`. Without
///   it the SDK looks for the host `push.` in front of the endpoint;
/// * an enabled messaging provider of the type Appwrite in the project.
///   Without one the server marks a push as failed, «No enabled provider
///   found.»;
/// * a signed-in user: the connection uses the session of the client.
///
/// Give it a `Push` nothing else uses: this takes its `onOpen`, `onClose`
/// and `onError`.
class PushClient {
  /// Creates a [PushClient] over the `Push` of the SDK.
  PushClient({
    required this._push,
    this._observer = const Option.none(),
    this._timeout = const Some(defaultCallTimeout),
  }) {
    _push
      ..onOpen(() => _events.add(const PushConnected()))
      ..onClose(() => _events.add(const PushDisconnected()))
      ..onError(
        (error) => _events.add(
          PushConnectionFailed(
            ReceivePushException.fromError(error, StackTrace.current),
          ),
        ),
      );
  }

  final Push _push;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final _events = StreamController<PushConnectionEvent>.broadcast();

  /// What happens to the connection from now on. A lost connection is made
  /// again by itself, so a failure here is for showing, not for a retry; but
  /// after [ReceivePushNotSignedIn] sign in and subscribe again.
  Stream<PushConnectionEvent> get connection => _events.stream;

  /// Receives the pushes sent to the signed-in user, as
  /// `ProjectMessagingClient.sendPush` with `users` sends them. The user
  /// needs no push target.
  ///
  /// Succeeds once the broker has confirmed: a push sent after that comes.
  ///
  /// [retry] has the broker keep the pushes missed while the connection was
  /// lost, and send them again. [background] also receives while the app is
  /// in the background, and shows a notification for each push, titled
  /// [title]; it needs the setup the SDK describes at `Push.subscribe`, so it
  /// is off unless asked for, unlike in the SDK. [notifyInForeground] shows
  /// the notifications while the app is on screen as well.
  TaskEither<ReceivePushException, PushFeed> forMe(
    void Function(ReceivedPush push) onPush, {
    bool background = false,
    Option<String> title = const Option.none(),
    bool retry = true,
    bool notifyInForeground = false,
  }) => _subscribe(
    'forMe',
    null,
    onPush,
    background: background,
    title: title,
    retry: retry,
    notifyInForeground: notifyInForeground,
  );

  /// Receives the pushes sent to the [topics], by their ids.
  ///
  /// The user must be on each topic already: a push target of the user, made
  /// at the Appwrite provider, is subscribed to it, by the app with
  /// `TopicSubscriptions` or by the server. Otherwise this fails with
  /// [ReceivePushTopicRefused], and receives from none of the [topics].
  ///
  /// The settings are those of [forMe].
  TaskEither<ReceivePushException, PushFeed> topics(
    List<String> topics,
    void Function(ReceivedPush push) onPush, {
    bool background = false,
    Option<String> title = const Option.none(),
    bool retry = true,
    bool notifyInForeground = false,
  }) => _subscribe(
    'topics',
    topics,
    onPush,
    background: background,
    title: title,
    retry: retry,
    notifyInForeground: notifyInForeground,
  );

  /// Ends every subscription and closes the connection. Call it before
  /// signing out: in the background the pushes of the user would come on.
  ///
  /// The client can be used again afterwards.
  void close() => _push.close();

  TaskEither<ReceivePushException, PushFeed> _subscribe(
    String method,
    List<String>? topics,
    void Function(ReceivedPush push) onPush, {
    required bool background,
    required Option<String> title,
    required bool retry,
    required bool notifyInForeground,
  }) =>
      TaskEither<ReceivePushException, PushFeed>(() async {
        var isLate = false;
        final subscribing = TaskEither.tryCatch(
          () async {
            final subscription = await _push.subscribe(
              topics,
              (message) {
                // Nobody holds a subscription that came too late.
                if (isLate) return;
                onPush(
                  ReceivedPush.of(
                    topic: message.topic,
                    payload: utf8.decode(message.payload, allowMalformed: true),
                  ),
                );
              },
              background: background,
              title: title.toNullable(),
              retry: retry,
              notifyInForeground: notifyInForeground,
            );
            if (isLate) subscription.unsubscribe();
            return PushFeed._(subscription);
          },
          ReceivePushException.fromError,
        );
        return subscribing.timedOut(_timeout, () {
          isLate = true;
          return const ReceivePushTimedOut();
        }).run();
      }).observed(
        _observer,
        ClientCall(
          client: 'PushClient',
          method: method,
          targetKind: CallTargetKind.messaging,
          target: 'push',
        ),
      );
}
