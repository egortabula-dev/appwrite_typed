# appwrite_typed_core

> What the typed Appwrite clients share, on the device and on the server.

Typed filters, sorts and column operators, geometries of point, line and
polygon columns (`GeoPoint`, `GeoLine`, `GeoPolygon`) with their filters by
distance and shape, pages of rows that decode one by
one (`PartialList`, `MappingFailure`), the `Option` mapper, enum values,
the failures every operation shares, `ClientObserver`, `RetryPolicy` and
call timeouts. The account of a user, `AuthAccount` with its targets, its
sessions, JWTs and sign-in tokens, identities, memberships, passkeys and
second factors, read from maps by `AccountReader`, and the failures of the users of the project
(`GetProjectUserException` and the rest), which the device and the server
both use. The description of a stored file, `StoredFile`, file links
(`FileLink`, `fileUrlOf`), the check of an upload against its bucket, and
the failures of files (`UploadFileException` and the rest). The models and failures of the locale, of images and of user photos, and
the presences of users, `UserPresence`, shared by both clients. Teams and their members, `AuthTeam` and `AuthTeamMember`, read with the
roles and preferences of a spec by `TeamReader`. Transactions as the server keeps them, `StoredTransaction`, with
`TransactionFields` and the failures of listing and deleting them. The executions of functions: `ExecutionId`, `ExecutionState`, the answer
of a function, `FunctionResponse`, and their failures. The id of a subscriber of a messaging topic, `SubscriberId`, made from
the topic and the target the same way on the device and on the server. It depends on no Appwrite SDK and runs on Dart `^3.8`, so
Appwrite's older function runtimes load it.

Applications do not depend on it directly:

- [`appwrite_typed`](../appwrite_typed) puts it on the Flutter SDK,
  `appwrite`, for the generated clients;
- [`appwrite_typed_server`](../appwrite_typed_server) puts it on the server
  SDK, `dart_appwrite`, for functions.

Both re-export it from their barrel.

`package:appwrite_typed_core/internal.dart` holds what those two packages
need and applications do not: `WireQuery`, `WireOperator` and
`WireCondition`, which build the strings the server reads the way the SDK
`Query` and `Operator` do, and the helpers of observers. Its names may
change in any release. Each of the two packages has a test that compares
those strings with its SDK's.

The version does not name the Appwrite server line: `3.x` works with Appwrite
`2.8.x`. What is supported, and how, is described in the
[README of appwrite_typed](../appwrite_typed/README.md), in Russian.

> Not affiliated with or endorsed by Appwrite.
