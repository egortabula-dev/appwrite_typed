# appwrite_typed_server

> The typed Appwrite core on the server, over `dart_appwrite`.

The core the typed clients share, [`appwrite_typed_core`](../appwrite_typed_core),
put on the Dart server SDK, `dart_appwrite 32.0.0`, for Appwrite functions
and backends. Dart `^3.8`, so Appwrite's older function runtimes load it.

- Everything of the core: typed filters and column operators, geometries
  and geo filters, `PartialList`, the shared failures, observers and
  retries.
- `isNoConnection` and `serverErrorCode` for the errors of `dart_appwrite`.
- `RowX.toModelMap` and `rowOrNone` for its rows.
- `AppwriteServer`: the connections of one execution of a function.
- `ProjectUsers`: the users of the project over the `Users` service, read
  into the `AuthAccount` of the core, with typed failures. The generator
  wraps it in `ProjectUsersClient` for a package with a `users` section.
- `HashedPassword`: a password hashed by another system, one class for
  each algorithm Appwrite checks, for `ProjectUsers.import`.
- `BucketFiles`: the files of one bucket, given by its id; the generator
  wraps it in the client of a bucket of the spec. `ProjectBuckets`: the
  buckets themselves. File URLs and `ImagePreview` on `dart_appwrite`.
- `FileTokens`: the tokens that open one file without a session, read into
  `FileToken`.
- `ProjectMessages`: sends emails, text messages and pushes, reads, changes
  and deletes them. `ProjectTopics`: the topics and their subscribers, with
  the subscriber ids the client package makes. The generated
  `ProjectMessagingClient` types them by the topics and pushes of the spec.
- `LocaleClient`, `AvatarsClient` and `ProjectPresences`: the locale lists,
  the images of the server with the photo of any user, and the presences of
  the users, written for any of them.
- `TransactionsClient`: runs operations of several clients as one
  transaction, and lists and deletes the transactions of the project.
- `FunctionExecutions`: runs a function with the key and reads every
  execution of it, whoever started it, and deletes them. The generator
  wraps it in the client of a function of the spec, with typed routes.
- `ProjectTeams`: the teams of the project, their preferences and members,
  added at once without an invitation. The generated `ProjectTeamsClient`
  types them by the roles and preferences of the spec.

```dart
import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';

Future<dynamic> main(final context) async =>
    AppwriteServer.fromHeaders(context.req.headers).match(
      (failure) => context.res.text('$failure', 500),
      (server) async {
        final asFunction = TablesDB(server.client);
        final asCaller = server.asUser.map(TablesDB.new);
        // ...
      },
    );
```

`client` acts with the key Appwrite gives the execution, `x-appwrite-key`:
with the scopes of the function, past the permissions of rows. `asUser` acts
as the signed in user who called the function, with the token in
`x-appwrite-user-jwt`, or is `None` when no user called it. The endpoint and
the project come from `APPWRITE_FUNCTION_API_ENDPOINT` and
`APPWRITE_FUNCTION_PROJECT_ID`. A missing one is a `ServerSetupFailure`:
`MissingEndpoint`, `MissingProject` or `MissingKey`.

Outside a function, `AppwriteServer.connect(endpoint:, project:, apiKey:)`
takes the server as it is. Each of the three accepts `selfSigned: true` for
a server with a certificate it signed itself.

The generator writes typed table clients over this package: a package
with `target: server`, and the tables a function lists in `uses`, whose
clients the routes of the function get for each execution, with its key.
The version does not name the Appwrite server line: `3.x` works with Appwrite
`2.8.x`. More, in Russian, in the
[README of appwrite_typed](../appwrite_typed/README.md#серверное-ядро).

## Tests

```bash
dart test
```

The live test in `test/live` runs against a real server and is skipped
unless `APPWRITE_API_KEY` is set (`APPWRITE_ENDPOINT` and `APPWRITE_PROJECT`
pick the server). It makes a table and a user of its own and deletes both.

> Not affiliated with or endorsed by Appwrite.
