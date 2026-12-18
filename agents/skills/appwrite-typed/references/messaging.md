# Messaging

Appwrite Messaging sends emails, SMS and pushes to topics, users and targets.
Read this file when a Flutter app subscribes the account's device, email or
phone to topics (`MessagingClient`), when the app reads the data of a push
(`PushData`) or receives Appwrite's own pushes over MQTT (`PushClient`), or when a function or backend sends messages and manages topics
and subscribers with an API key (`ProjectMessagingClient`). The Flutter side
uses `appwrite_typed` and the SDK `appwrite`; the server side uses
`appwrite_typed_server` and `dart_appwrite`.

## Contents

- Spec
- What is generated
- Targets: what gets subscribed
- Subscribe and unsubscribe (Flutter)
- Push kinds: `PushData`
- Receive pushes over MQTT: `PushClient`
- Send messages (server)
- Read, change, delete messages (server)
- Topics and subscribers (server)
- Failures
- Not supported / limits
- See also

## Spec

```yaml
packages:
  auth_client:                 # Flutter
    auth: { ... }
    messaging:
      topics: [news, promo]    # ids of topics on the server
      push:                    # optional: kinds of push and what each carries
        newComment:
          postId: string
          commentCount: int
        promo:
          code: string
          percent: { type: int, optional: true }
          channel: { type: enum, values: [inbox, banner] }

  accounts_server:
    target: server
    users: {}                  # optional; user ids are AuthUserId either way
    messaging:                 # same grammar; write the same push kinds here
      topics: [news, promo]
      push:
        promo:
          code: string
```

- `topics` are ids of topics that exist on the server, each once, as text (a
  numeric id goes in quotes). Topics have no schema: nothing is pulled into
  the snapshot and the generator does not check that they exist (that would
  need the `topics.read` scope). A missing topic shows up at call time as
  `…TopicNotFound` / `…NotFound`.
- `topics` may be left out in a `target: server` package or in `uses` of a
  function: the client then sends to users and targets only.
- Value names are lowerCamelCase. A `push` kind is lowerCamelCase or
  snake_case; its name is the value of `type` in the data (`new_lead:` gives
  `NewLeadPush` with `type: new_lead`). Two kinds giving one class are an
  error. Value types: `string`,
  `int`, `double`, `bool`, `enum` (with `values`). A value is required unless
  `optional: true`. The names `type` and `toData` are taken.
- Writing the same `push` in the app package and in the server package gives
  the same classes on both sides, so the server sends exactly what the app
  parses.

## What is generated

Examples: `examples/blog/auth_client/lib/src/messaging_client.dart`,
`examples/blog/auth_client/lib/src/models/messaging_topic.dart`,
`examples/blog/auth_client/lib/src/models/push_data.dart`,
`examples/blog/accounts_server/lib/src/project_messaging_client.dart`.

| Name | Where | What |
|---|---|---|
| `enum MessagingTopic` | both | one constant per topic; `.id` is the server id; `MessagingTopic.of(String id)` gives `Option<MessagingTopic>` |
| `sealed class PushData` | both, with `push` | `PushData.fromData(Map<String, Object?>)` -> `Option<PushData>`; `toData()` -> `Map<String, String>` |
| `NewCommentPush`, `PromoPush`, ... | both | one final class per kind (kind name + `Push`) |
| `PromoPushChannel` | both | one enum per `enum` value (class name + value name) |
| `MessagingClient` | Flutter | subscribe / unsubscribe targets of the signed-in account |
| `ProjectMessagingClient` | server | send and manage messages, topics, subscribers |

Topic constant names come from the id. An id that collides with an enum member
gets a suffix: topic `id` is `MessagingTopic.idValue`. Two ids that give one
Dart name (`in-progress` and `in_progress`) are rejected by the generator.

## Targets: what gets subscribed

A target is an address of an account: a device (push), its email or its phone.
Ids are typed: `TargetId`, and `PushTargetId implements TargetId` for devices,
so a push target id is accepted wherever a `TargetId` is.

- Device: `auth.registerPushTarget(token: fcmToken)` returns an
  `AuthUserPushTarget` (`AuthPushTarget<AuthUserId>`) whose `id` is a
  `PushTargetId`. See [auth.md](auth.md).
- Email and SMS targets are created by the server when the account gets an
  email or phone. Read them from the account (`AuthUser`): `targets` (all),
  `emailTargets`, `smsTargets`, `pushTargets`.
- `AuthTarget` is sealed: `AuthEmailTarget` (`email`), `AuthSmsTarget`
  (`phone`), `AuthPushTarget` (`token`), `AuthOtherTarget` (a kind this
  package does not know; reading the account does not fail on it). All have
  `id`, `userId`, `providerId`, `isExpired`, `registeredAt`.
- `registerPushTarget`, `updatePushTarget` and `removePushTarget` re-read the
  account, so `auth.state` holds the fresh target list (one extra request per
  call).

## Subscribe and unsubscribe (Flutter)

```dart
final messaging = MessagingClient(messaging: Messaging(client));
// also: observer, timeout (no retry: these are writes)

final subscribed = await messaging
    .subscribe(topic: MessagingTopic.news, targetId: target.id)
    .run();                                   // Either<SubscribeToTopicException, SubscriberId>

subscribed.match(
  (failure) => switch (failure) {
    SubscribeToTopicAlreadySubscribed() => null,     // fine: nothing changed
    SubscribeToTopicTopicNotFound() => reportMissingTopic(),
    SubscribeToTopicForbidden() => showNotAllowed(),
    SubscribeToTopicNotSignedIn() => goToSignIn(),
    _ => showError(failure),
  },
  (_) => markSubscribed(),
);

await messaging
    .unsubscribe(topic: MessagingTopic.news, targetId: target.id)
    .run();                                   // Either<UnsubscribeFromTopicException, Unit>
```

Subscribe the account's email:

```dart
final user = ...;                              // AuthUser from auth.restore() or auth.state
if (user.emailTargets.firstOption case Some(value: final email)) {
  await messaging
      .subscribe(topic: MessagingTopic.news, targetId: email.id)
      .run();
}
```

- **Nothing to store.** The subscriber id is derived from topic id and target
  id (`SubscriberId.of(topicId, targetId)`, a hash), so `unsubscribe` takes
  the same topic and target as `subscribe`.
- **Repeating is safe.** A second subscribe of the same pair, including after
  a lost connection, fails with `SubscribeToTopicAlreadySubscribed` and changes
  nothing. Treat it as success.
- **Subscribers made elsewhere** (console, server code, raw SDK calls) have a
  different id; `unsubscribe` returns `UnsubscribeFromTopicNotSubscribed`.
  Remove them with `removeSubscriber(topic:, subscriberId:)`, which takes the
  id explicitly. A `ProjectMessagingClient.subscribe` on the server uses the
  same derived id, so either side can unsubscribe what the other subscribed.
- **Who may subscribe** is set on the topic on the server (its `subscribe`
  roles, e.g. `users`). Otherwise `Forbidden`; a guest gets `NotSignedIn`.
- `UnsubscribeFromTopicNotSubscribed` can be treated as success when you only
  need "not subscribed".

## Push kinds: `PushData`

The data of a push is a flat map. The kind travels under the key `type`, and
every value is sent as text, as FCM/APNs carry it (`int` 20 goes as `'20'`).

```dart
// App: the map is ReceivedPush.data of PushClient, or RemoteMessage.data of
// firebase_messaging.
switch (PushData.fromData(message.data)) {
  case Some(value: NewCommentPush(:final postId)):
    openPost(postId);
  case Some(value: PromoPush(:final code, :final percent)):
    showPromo(code, percent);                 // percent: Option<int>
  case None():
    break;                                    // unknown kind or bad data
}
```

- `fromData` accepts text and JSON values alike (it reads both the push map and
  `PushContent.data` of a message read on the server).
- `fromData` gives `None` when the kind is not in the spec (a newer server), a
  required value is missing, or a value does not fit its type. A push never
  breaks the app.
- Optional values are `Option<T>`; enum values are the generated enum (no
  `EnumValue` wrapper: an unknown value gives `None` for the whole push).
- Receiving a push sent through FCM or APNs (`firebase_messaging`) is outside
  the package. Appwrite's own pushes: next section.

## Receive pushes over MQTT: `PushClient`

Appwrite 2.8 delivers pushes itself, without FCM or APNs, over an MQTT
connection the app keeps. `PushClient` is hand-written in `appwrite_typed`;
nothing goes in the spec.

```dart
final client = Client()
    .setEndpoint('https://appwrite.example.com/v1')
    .setProject('my-project')
    .setPushEndpoint('mqtts://appwrite.example.com:8883');
final push = PushClient(push: Push(client)); // a Push nothing else uses

final result = await push.forMe((received) => handle(received.data)).run();
// Either<ReceivePushException, PushFeed>
await push.topics(['news'], (received) => show(received.title)).run();
push.close(); // before signing out
```

- Needed: `setPushEndpoint` (otherwise the SDK tries the host `push.<host>`),
  port 8883 open, an enabled provider of type Appwrite in the project
  (otherwise the message is `failed`, "No enabled provider found."), a
  signed-in user on the same `Client`.
- `forMe` gets what the server sends with `sendPush(users: [id])`; no push
  target needed. `topics` needs the user on the topic already: a push target
  registered with the `providerId` of the Appwrite provider and subscribed to
  the topic. Otherwise `ReceivePushTopicRefused(topic)` for the whole call.
- `ReceivedPush`: `topic`, `messageId`, `title`, `body` (`Option`s), `data`,
  `notification`, `isHighPriority`, `payload`. A push may come twice after a
  lost connection: compare `messageId`.
- `PushFeed`: `unsubscribe()`, `update(...)`. `push.connection`: stream of
  `PushConnected`, `PushDisconnected`, `PushConnectionFailed(failure)`; the
  SDK reconnects by itself.
- `background` is **off** by default, unlike in the SDK. Turning it on needs
  the app setup described at the SDK's `Push.subscribe`.
- `ReceivePushException`: `NoConnection`, `TimedOut`, `NotSignedIn`,
  `TopicRefused`, `RateLimited`, `Closed`, `ServerError`, `Unexpected`. The
  broker sends no codes: they are told apart by text.

## Send messages (server)

```dart
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:accounts_server/accounts_server.dart';

final messaging = ProjectMessagingClient(messaging: Messaging(server.client));

await messaging
    .sendPush(
      title: const Some('Sale'),
      body: const Some('20% off today'),
      data: const Some(PromoPush(code: 'SALE', channel: PromoPushChannel.banner)),
      topics: [MessagingTopic.promo],
    )
    .run();                                   // Either<SendProjectMessageException, ProjectMessage>

await messaging
    .sendEmail(
      subject: 'Welcome',
      content: '<b>Hello</b>',
      html: true,
      users: [userId],                        // AuthUserId: all email targets of the user
      delivery: MessageDelivery.at(DateTime.now().add(const Duration(hours: 1))),
    )
    .run();

await messaging.sendSms(content: 'Code 1234', targets: [smsTargetId]).run();
```

- Recipients: `topics` (`List<MessagingTopic>`), `users` (`List<AuthUserId>`,
  every target of that kind), `targets` (`List<TargetId>`); `sendEmail` also
  takes raw `emails`, `cc`, `bcc` (targets), `attachments`
  (`List<MessageFile>`), `replyToEmail`, `replyToName`.
- `sendPush` extras: `action`, `image` (`Option<MessageFile>`), `icon`,
  `sound`, `color`, `tag`, `badge`, `contentAvailable`, `critical`,
  `highPriority` (default true). A push with neither `title` nor `body` is
  silent: only `data` arrives.
- `MessageFile(bucketId: ..., fileId: ...)` points to a file in Storage
  (`MessageFile.parse('bucket:file')` too).
- `id: Some(MessageId('...'))` makes a retry safe: a repeat fails with
  `SendProjectMessageAlreadyExists`.
- `delivery`: `MessageDelivery.now()` (default), `.at(DateTime)`, or
  `.draft()` (kept, never sent until changed).
- Without an enabled provider of that kind the server accepts the message and
  it ends `failed` with "No enabled provider found." in `deliveryErrors`.
  Providers (SMTP, FCM, APNs, Twilio, ...) are project settings; this client
  does not configure them.
- A message with no recipients, or an SMS to an email target, is
  `SendProjectMessageRejected`.

## Read, change, delete messages (server)

```dart
final msg = await messaging.getMessage(messageId).run();
msg.match(log, (message) {
  switch (message.content) {
    case PushContent(:final data):
      log('${PushData.fromData(data)}');           // same classes as the app
    case EmailContent(:final subject):
      log(subject);
    case SmsContent() || OtherContent():
      break;
  }
});

// Send a draft now:
await messaging
    .updatePush(messageId, delivery: const Some(MessageDelivery.now()))
    .run();

// Page through messages (newest first):
final page = await messaging.getMessages(search: const Some('promo')).run();
// next: after: page.nextRowId.map(MessageId.new)

final targets = await messaging.getMessageTargets(messageId).run(); // PartialList<MessageTarget>
await messaging.deleteMessage(messageId).run();
```

- `ProjectMessage`: `id` (`MessageId`), `content` (sealed `MessageContent`:
  `EmailContent`, `SmsContent`, `PushContent`, `OtherContent`), `topics`,
  `users` (strings), `targets`, `status` (`MessageStatus.draft`, `scheduled`,
  `processing`, `sent`, `failed`), `scheduledAt`, `deliveredAt`,
  `deliveredTotal`, `deliveryErrors`, `createdAt`, `updatedAt`.
- `updateEmail` / `updateSms` / `updatePush` are partial: each argument is an
  `Option`, and what is `None` stays. A value can be replaced but not cleared
  (the SDK does not send empty fields).
- A scheduled message whose time has not come is deleted and does not go
  out (Appwrite 2.8). Once its time has come: `DeleteProjectMessageScheduled`.
  On 2.7 every scheduled message was refused so (make it a draft first with
  `update…(delivery: const Some(MessageDelivery.draft()))`). Deleting a
  message that is being sent does not stop it.
- `scheduledAt` is read from Appwrite 2.8; 2.7 stored the time but returned
  it empty, so it was `None` there.
- `MessageTarget`: `id`, `userId`, `kind` (`email`, `sms`, `push`), `address`,
  `providerId`, `isExpired`. The address (device token, email) is left out of
  `toString`.

## Topics and subscribers (server)

```dart
await messaging
    .createTopic(MessagingTopic.news, name: 'News', subscribe: ['users'])
    .run();                                   // users may subscribe their own targets

await messaging.updateTopic(MessagingTopic.news, description: const Some('Weekly')).run();

// All topics of the project, including those not in the spec:
final topics = await messaging.getTopics().run();
topics.match(log, (page) {
  for (final topic in page.items) {
    if (MessagingTopic.of(topic.id) case None()) log('not in the spec: ${topic.id}');
  }
});

// Subscribe a user's target from the server; same SubscriberId as the app makes.
await messaging.subscribe(topic: MessagingTopic.news, targetId: targetId).run();
await messaging.unsubscribe(topic: MessagingTopic.news, targetId: targetId).run();
await messaging
    .getSubscriber(topic: MessagingTopic.news, subscriberId: SubscriberId.of('news', targetId))
    .run();
final subs = await messaging.getSubscribers(MessagingTopic.news).run();
```

| Method | Failure |
|---|---|
| `createTopic(topic, {name, description, subscribe, qos, expiry})` | `CreateProjectTopicException` |
| `getTopic(topic)`, `getSubscriber({topic, subscriberId})` | `GetProjectTopicException` |
| `getTopics({search, limit, after, total})`, `getSubscribers(topic, {...})` | `ListProjectTopicsException` |
| `updateTopic(topic, {...})`, `subscribe({topic, targetId})` | `UpdateProjectTopicException` |
| `deleteTopic(topic)`, `unsubscribe(...)`, `removeSubscriber({topic, subscriberId})` | `DeleteProjectTopicException` |

- `ProjectTopic`: `id` (String), `name`, `description`, `subscribe` (roles),
  `emailTotal`, `smsTotal`, `pushTotal`, `qos` (`Option<TopicQos>`:
  `atMostOnce`, `atLeastOnce`), `expiry` (`Option<Duration>`), dates. `qos`
  and `expiry` are Appwrite Push settings and cannot be removed once set.
- `TopicSubscriber`: `id` (`SubscriberId`), `topicId`, `target`
  (`MessageTarget`), `userName`, `createdAt`.
- Subscribing twice: `UpdateProjectTopicAlreadyExists`; missing target or
  topic: `UpdateProjectTopicNotFound`.
- Server methods take `MessagingTopic`, so only spec topics can be managed by
  the generated client. Without the generator use `ProjectMessages` and
  `ProjectTopics` from `appwrite_typed_server`: topic ids are strings and push
  data is a map.
- Key scopes: `messages.*`, `topics.*`, `subscribers.*`, `targets.read`.

## Failures

**Flutter.** `SubscribeToTopicException`: `AlreadySubscribed`,
`TopicNotFound`, `TargetNotFound` (the account has no such target; a target of
another account looks the same), `NotSignedIn`, `Forbidden`, `RateLimited`,
`Rejected`, `NoConnection`, `TimedOut`, `ServerError`, `Unexpected`.
`UnsubscribeFromTopicException` (`unsubscribe`, `removeSubscriber`):
`NotSubscribed`, `TopicNotFound`, `NotSignedIn`, `Forbidden`, `RateLimited`,
`NoConnection`, `TimedOut`, `ServerError`, `Unexpected`. Full names:
`SubscribeToTopicTopicNotFound`, `UnsubscribeFromTopicNotSubscribed`, ...

**Server.** Shared variants: `…NoConnection`, `…TimedOut`, `…Forbidden` (key
scope), `…RateLimited`, `…ServerError`, `…Unexpected`.

| Type | Specific variants |
|---|---|
| `SendProjectMessageException` | `NotFound` (a recipient), `AlreadyExists` (id taken), `Rejected`, `Malformed` |
| `UpdateProjectMessageException` | `NotFound`, `Rejected`, `Malformed` |
| `GetProjectMessageException` (`getMessage`, `getMessageTargets`) | `NotFound`, `Malformed` |
| `ListProjectMessagesException` | `Rejected` |
| `DeleteProjectMessageException` | `NotFound`, `Scheduled` |
| `CreateProjectTopicException` | `AlreadyExists`, `Rejected`, `Malformed` |
| `GetProjectTopicException` | `NotFound` (topic or subscriber), `Malformed` |
| `ListProjectTopicsException` | `NotFound`, `Rejected` |
| `UpdateProjectTopicException` | `NotFound`, `AlreadyExists` (already subscribed), `Rejected`, `Malformed` |
| `DeleteProjectTopicException` | `NotFound` |

## Not supported / limits

- Listing the account's own subscriptions on the client: the client SDK has no
  such call. Keep the state in the app or ask a function.
- Creating topics or sending messages from the Flutter app: server only.
- Configuring providers (SMTP, FCM, APNs, SMS): a project setting, not in the
  package.
- Receiving pushes sent through FCM or APNs: use `firebase_messaging`, then
  `PushData.fromData`. `PushClient` gets only Appwrite's own; its background
  delivery was not checked on a device.
- Live-checked on the client: the account lists its email and device targets;
  subscribing to a missing topic gives `TopicNotFound`; a push target
  subscribed to a real topic gets its pushes (2.8.0). Repeat, unsubscribe, a
  foreign target and guest were not run live; their variants come from
  Appwrite sources.
  SMS targets were never checked live.
- Server side was checked live on 2.7.3 without providers: drafts, scheduled
  SMS, `Scheduled` on delete, subscriber ids, `failed` emails.

## See also

- [auth.md](auth.md): `registerPushTarget`, `updatePushTarget`, `removePushTarget`,
  `AuthUser.targets`.
- [server.md](server.md): `AppwriteServer.connect`, API key scopes.
- [functions.md](functions.md): `messaging` inside `uses` of a function.
- [storage.md](storage.md): files for `MessageFile` attachments and push images.
- [errors.md](errors.md), [testing.md](testing.md), [limits.md](limits.md).
- README sections «Messaging: подписка на темы», «Виды пушей: `push`»,
  «Messaging на сервере: `ProjectMessagingClient`».

<!-- app-names: Weekly Welcome -->
