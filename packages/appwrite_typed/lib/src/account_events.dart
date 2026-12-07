import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/realtime_link.dart';
import 'package:appwrite_typed/src/row_events.dart';
import 'package:fpdart/fpdart.dart';

/// Watches the account the requests are made by, and calls [ask] whenever it
/// may not be what it was: to learn whether the session goes on and what the
/// account is like now. Gives what went wrong.
///
/// An event is only a reason to ask. Not every end of a session has an event
/// of its own: a changed password ends the others, a new session can push out
/// the oldest. The start is a reason too: the session may have ended before.
///
/// A lost connection gives [WatchNoConnection], and once it is back the
/// server is asked again: what happened meanwhile was not sent.
///
/// [isKnown] tells an event that brings nothing new, by the moment of the
/// change it is about.
///
/// Part of the machinery of the auth client; not exported from the package.
Stream<WatchException> watchAccount({
  required Realtime realtime,
  required Future<Option<WatchException>> Function() ask,
  required bool Function(String updatedAt) isKnown,
}) => Stream.multi((controller) {
  var isAsking = false;
  var isDue = false;

  // One question at a time, and one more when something came meanwhile.
  Future<void> inquire() async {
    isDue = true;
    if (isAsking) return;
    isAsking = true;
    while (isDue && controller.hasListener) {
      isDue = false;
      (await ask()).map(controller.add);
    }
    isAsking = false;
  }

  Either<WatchException, RealtimeSubscription>.tryCatch(
    () => realtime.subscribe(['account']),
    WatchException.fromError,
  ).match(
    (exception) => unawaited((controller..add(exception)).close()),
    (subscription) {
      final link = RealtimeLink.of(realtime);
      final watch = link.map(
        (link) => link.join(
          onLost: () => controller.add(const WatchNoConnection()),
          onBack: () => unawaited(inquire()),
          revive: () => unawaited(subscription.update()),
        ),
      );
      void leave() => watch.map((watch) => watch.leave());
      var isEnded = false;
      final messages = subscription.stream.listen(
        (message) {
          if (_matters(message, isKnown)) unawaited(inquire());
        },
        onError: (Object error, StackTrace stackTrace) {
          // The link has told the listener about the socket that ended
          // with it.
          if (link case Some(
            value: final link,
          ) when link.isSocketError(error)) {
            return;
          }
          controller.add(WatchException.fromError(error, stackTrace));
        },
        onDone: () {
          isEnded = true;
          leave();
          unawaited(controller.close());
        },
      );
      controller.onCancel = () async {
        leave();
        // The SDK ended the subscription itself, as `disconnect` does, and
        // is going through its subscriptions: leave them alone.
        if (isEnded) return;
        // Closing the subscription does not wait for the messages to stop.
        unawaited(messages.cancel());
        await subscription.close();
      };
      unawaited(inquire());
    },
  );
});

/// The events after which the account, or its sessions, may be different.
final _telling = RegExp(
  r'^users\.\*\.(update|delete|sessions|targets|verification\.\*\.update)'
  r'(\.|$)',
);

bool _matters(
  RealtimeMessage message,
  bool Function(String updatedAt) isKnown,
) =>
    message.events.any(_telling.hasMatch) &&
    switch (message.payload[r'$updatedAt']) {
      // The answer to the client's own change tells the same as its event.
      final String updatedAt
          when message.events.any(
            (event) => event.startsWith('users.*.update'),
          ) =>
        !isKnown(updatedAt),
      _ => true,
    };
