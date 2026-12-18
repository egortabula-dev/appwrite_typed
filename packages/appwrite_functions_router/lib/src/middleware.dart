import 'dart:async';
import 'dart:convert';

import 'package:appwrite_functions_router/src/route_error.dart';
import 'package:appwrite_functions_router/src/route_request.dart';
import 'package:appwrite_functions_router/src/route_response.dart';

/// Answers a request.
///
/// A handler refuses by throwing a [RouteError].
typedef RouteHandler = FutureOr<RouteResponse> Function(RouteRequest req);

/// Changes an answer before it is sent; see `FunctionRouter.beforeSend`.
typedef ResponseHook =
    FutureOr<RouteResponse> Function(RouteRequest req, RouteResponse response);

/// Wraps a handler: runs code before it, after it, or instead of it.
///
/// ```dart
/// Middleware timing = (next) => (req) async {
///   final watch = Stopwatch()..start();
///   final response = await next(req);
///   return response.withHeaders({'server-timing': 'app;dur=${watch.elapsedMilliseconds}'});
/// };
/// ```
typedef Middleware = RouteHandler Function(RouteHandler next);

/// Middleware that runs [hook] before the handler.
///
/// When [hook] returns a response, it is the answer and the handler does
/// not run. A hook refuses by throwing a [RouteError].
Middleware onRequest(
  FutureOr<RouteResponse?> Function(RouteRequest req) hook,
) =>
    (next) =>
        (req) async => await hook(req) ?? await next(req);

/// Middleware that runs [hook] on the answer of the handler, and sends what
/// [hook] returns.
///
/// A refusal thrown by the handler is not an answer yet, so [hook] does not
/// see it.
Middleware onResponse(
  FutureOr<RouteResponse> Function(RouteRequest req, RouteResponse response)
  hook,
) =>
    (next) =>
        (req) async => hook(req, await next(req));

/// Lets through only a signed-in caller.
///
/// Without one, answers 401. With [allow], answers 403 when it returns
/// false for the caller.
///
/// ```dart
/// router.use(requireUser(allow: (req, userId) => admins.contains(userId)));
/// ```
Middleware requireUser({
  FutureOr<bool> Function(RouteRequest req, String userId)? allow,
}) => onRequest((req) async {
  final userId = req.userId;
  if (userId == null) {
    throw const RouteError.unauthorized('Sign in to call this route.');
  }
  if (allow != null && !await allow(req, userId)) {
    throw const RouteError.forbidden('This route is not allowed to you.');
  }
  return null;
});

/// Lets through only a caller that sends [secret] in the [header], such as
/// another backend that holds the secret.
///
/// Answers 401 when the header is missing and 403 when it holds another
/// value. Throws [ArgumentError] right away when [secret] is empty, which
/// is what an unset variable gives, so the guard never lets through a caller
/// that sends an empty header.
///
/// Appwrite sends every execution an `x-appwrite-key`, whoever called it,
/// so that header cannot tell a backend from a user.
///
/// ```dart
/// router.use(
///   requireSecret(const AppwriteEnvironment().variable('REPORTS_SECRET') ?? ''),
/// );
/// ```
Middleware requireSecret(String secret, {String header = 'x-function-secret'}) {
  if (secret.isEmpty) {
    throw ArgumentError.value(secret, 'secret', 'must not be empty');
  }
  final expected = utf8.encode(secret);
  return onRequest((req) {
    final sent = req.header(header);
    if (sent == null || sent.isEmpty) {
      throw RouteError.unauthorized('Send the secret in $header.');
    }
    if (!_equal(utf8.encode(sent), expected)) {
      throw const RouteError.forbidden('The secret is wrong.');
    }
    return null;
  });
}

/// Lets through only a caller that signs in with HTTP basic authentication,
/// such as a webhook of Appwrite with its username and password set.
///
/// This is how a function tells a webhook of Appwrite from a forged call.
/// The webhook signs its body too, in `x-appwrite-webhook-signature-256`,
/// but that never reaches a function: Appwrite drops every `x-appwrite-*`
/// header sent to the domain of a function.
///
/// Answers 401 with `www-authenticate` when the header is missing, is not
/// basic authentication, or names another [username] or [password]. Throws
/// [ArgumentError] right away when either is empty, which is what an unset
/// variable gives, or when [username] has a colon, which the scheme cannot
/// carry.
///
/// ```dart
/// router.post(
///   '/webhooks/appwrite',
///   onWebhook,
///   middleware: [
///     requireBasicAuth(
///       username: 'appwrite',
///       password: const AppwriteEnvironment().variable('WEBHOOK_PASSWORD') ?? '',
///     ),
///   ],
/// );
/// ```
Middleware requireBasicAuth({
  required String username,
  required String password,
}) {
  if (username.isEmpty || username.contains(':')) {
    throw ArgumentError.value(
      username,
      'username',
      'must not be empty or have a colon',
    );
  }
  if (password.isEmpty) {
    // The value is left out: an error ends up in logs.
    throw ArgumentError('must not be empty', 'password');
  }
  final expected = utf8.encode('$username:$password');
  return onRequest((req) {
    final sent = _basicCredentials(req.header('authorization'));
    if (sent == null || !_equal(sent, expected)) {
      throw const RouteError(
        401,
        message: 'Send the username and password of this route.',
        headers: {'www-authenticate': 'Basic charset="UTF-8"'},
      );
    }
    return null;
  });
}

/// The bytes of `username:password` in [header]; null when it holds none.
List<int>? _basicCredentials(String? header) {
  const scheme = 'basic ';
  if (header == null || !header.toLowerCase().startsWith(scheme)) return null;
  try {
    return base64.decode(header.substring(scheme.length).trim());
  } on FormatException {
    return null;
  }
}

/// Compares in time that does not depend on where the two differ.
bool _equal(List<int> a, List<int> b) {
  var diff = a.length ^ b.length;
  for (var i = 0; i < b.length; i++) {
    diff |= (i < a.length ? a[i] : 0) ^ b[i];
  }
  return diff == 0;
}
