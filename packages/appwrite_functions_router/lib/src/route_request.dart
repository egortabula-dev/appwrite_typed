import 'dart:convert';
import 'dart:typed_data';

import 'package:appwrite_functions_context/appwrite_functions_context.dart';
import 'package:appwrite_functions_router/src/route_error.dart';

/// The request a handler gets: the context of the execution, and what the
/// router made of it.
final class RouteRequest {
  /// The request of [context], matched by the route [pattern] with
  /// [params].
  RouteRequest(
    this.context, {
    this.pattern,
    Map<String, String> params = const {},
  }) : params = Map.unmodifiable(params);

  /// The context of the execution: logging, environment, typed headers.
  final AppwriteContext context;

  /// The pattern of the route that matched, such as `/reports/:reportId`;
  /// null for a schedule, an event or an email.
  final String? pattern;

  /// The path parameters, decoded.
  final Map<String, String> params;

  /// Values middleware hands on to the handler, such as the caller's
  /// profile a guard has loaded.
  final Map<String, Object?> attributes = {};

  /// The method.
  HttpMethod get method => context.req.method;

  /// The path as it arrived, percent-encoded.
  String get path => context.req.path;

  /// What started the execution.
  AppwriteTrigger get trigger => context.req.headers.trigger;

  /// The event that started the execution, such as
  /// `users.u1.create`; null unless [trigger] is an event.
  String? get event => context.req.headers.event;

  /// The id of the signed-in caller; null when nobody signed in.
  String? get userId => context.req.headers.userId;

  /// The JWT of the signed-in caller, to act as them with a server SDK
  /// (`Client().setJWT(...)`); null when nobody signed in. It is a secret:
  /// never log it or send it back.
  String? get userJwt => context.req.headers.userJwt;

  /// The JWT to act as the caller with: [userJwt], or the token the caller
  /// sent in `authorization: Bearer <token>`, which is how it comes through
  /// the domain of the function. Null when there is neither.
  ///
  /// Appwrite has not checked a token from `authorization`: it proves who
  /// calls only once a call to Appwrite made with it succeeds. It is a
  /// secret: never log it or send it back.
  String? get callerJwt =>
      userJwt ??
      switch (header('authorization')) {
        final value? when value.toLowerCase().startsWith('bearer ') =>
          switch (value.substring(7).trim()) {
            '' => null,
            final token => token,
          },
        _ => null,
      };

  /// The id of this execution, to find it in the console or tie log lines
  /// together; null when Appwrite does not send one, as for an email.
  String? get executionId => switch (context.req.headers.executionId) {
    '' => null,
    final id => id,
  };

  /// The path parameter [name].
  ///
  /// Throws [StateError] when the route has no such parameter: that is a
  /// mistake in the code, not in the request.
  String param(String name) =>
      params[name] ??
      (throw StateError(
        'The route ${pattern ?? '(none)'} has no parameter "$name".',
      ));

  /// Writes [message] to the log of this execution, and then [data] as a
  /// line of its own, Maps and Lists pretty-printed. The same as
  /// `context.log`: the line stays with this execution while others run
  /// in the same process.
  void log(Object? message, [Object? data]) => context.log(message, data);

  /// Writes [message] to the errors of this execution, and then [data] as
  /// a line of its own. The same as `context.error`.
  void error(Object? message, [Object? data]) => context.error(message, data);

  /// The header [name], whatever its case; null when it was not sent.
  String? header(String name) => context.req.headers.value(name);

  /// The query parameters.
  Map<String, String> get query => {
    for (final MapEntry(:key, :value) in context.req.query.entries)
      key: '$value',
  };

  /// The body as text.
  String get text => context.req.bodyText;

  /// The body as bytes.
  Uint8List get bytes => context.req.bodyBinary;

  /// The body decoded as JSON; null when there is no body.
  ///
  /// Throws a [RouteError] with 400 when the body is not JSON.
  Object? get json {
    if (!_decoded) {
      _decoded = true;
      final text = this.text;
      if (text.isNotEmpty) {
        try {
          _json = jsonDecode(text);
        } on FormatException {
          _jsonError = const RouteError.badRequest(
            'The request body is not valid JSON.',
          );
        }
      }
    }
    if (_jsonError case final error?) throw error;
    return _json;
  }

  bool _decoded = false;
  Object? _json;
  RouteError? _jsonError;

  /// The body as a JSON object.
  ///
  /// Throws a [RouteError] with 400 when the body is not a JSON object.
  Map<String, dynamic> get jsonMap => switch (json) {
    final Map<String, dynamic> map => map,
    _ => throw const RouteError.badRequest(
      'The request body must be a JSON object.',
    ),
  };

  /// The body as the fields of a form sent as
  /// `application/x-www-form-urlencoded`, as HTML forms and many form
  /// builders send it: `name=Ann&city=Riga`. A name given twice keeps its
  /// last value; `+` is a space.
  ///
  /// Throws a [RouteError] with 400 when the body does not decode.
  Map<String, String> get form {
    try {
      return Uri.splitQueryString(text);
    } on ArgumentError {
      throw const RouteError.badRequest(
        'The request body is not a form: it does not decode.',
      );
    } on FormatException {
      throw const RouteError.badRequest(
        'The request body is not a form: it does not decode.',
      );
    }
  }

  /// The body as a JSON array.
  ///
  /// Throws a [RouteError] with 400 when the body is not a JSON array.
  List<dynamic> get jsonList => switch (json) {
    final List<dynamic> list => list,
    _ => throw const RouteError.badRequest(
      'The request body must be a JSON array.',
    ),
  };
}
