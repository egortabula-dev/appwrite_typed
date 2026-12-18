import 'dart:async';
import 'dart:typed_data';

import 'package:appwrite_functions_context/appwrite_functions_context.dart';
import 'package:appwrite_functions_router/src/event_pattern.dart';
import 'package:appwrite_functions_router/src/middleware.dart';
import 'package:appwrite_functions_router/src/path_pattern.dart';
import 'package:appwrite_functions_router/src/route_error.dart';
import 'package:appwrite_functions_router/src/route_request.dart';
import 'package:appwrite_functions_router/src/route_response.dart';

/// Routes the executions of an Appwrite function to handlers.
///
/// ```dart
/// final router = FunctionRouter(logRequests: true)
///   ..get('/reports/:reportId', (req) async {
///     final report = await store.find(req.param('reportId'));
///     if (report == null) throw const RouteError.notFound();
///     return RouteResponse.json(report);
///   })
///   ..onSchedule((req) async {
///     await store.purgeOld();
///     return const RouteResponse.empty();
///   });
///
/// Future<dynamic> main(dynamic context) => router.handle(context);
/// ```
///
/// An HTTP execution goes to the route whose method and path match. A
/// path no route has is answered 404; a path that routes have, but not for
/// this method, 405 with `Allow`. When several patterns match a path, the
/// one with a static segment where the others have a parameter wins.
///
/// A scheduled execution goes to [onSchedule], an event to the most
/// specific [onEvent] whose pattern matches it, an email to [onEmail]. One
/// the router has no handler for, and one started by a trigger the router
/// does not know, is answered 404 `trigger_not_handled` and logged with
/// `ctx.error`: it is never routed by path, so a handler written for
/// callers does not get it.
///
/// A [RouteError] thrown by a handler or a middleware becomes its answer.
/// Any other exception is logged with `ctx.error` and answered 500, with a
/// body that tells nothing about it. Every answer, refusals included, goes
/// through the hooks added with [beforeSend].
final class FunctionRouter {
  /// A router with no routes. With [logRequests], it logs one line per
  /// execution: the route, the status and the time, never the path itself.
  FunctionRouter({this.logRequests = false});

  /// Whether to log a line per execution.
  final bool logRequests;

  final List<_Route> _routes = [];
  final List<Middleware> _middleware = [];
  final List<_EventRoute> _events = [];
  final List<ResponseHook> _beforeSend = [];
  final Map<_Route, RouteHandler> _pipelines = {};
  _Trigger? _schedule;
  _Trigger? _email;
  bool _mounted = false;

  /// Adds the route [method] [path] answered by [handler], with its own
  /// [middleware], run inside the router's.
  ///
  /// Throws [ArgumentError] when [path] is not a valid pattern, or when the
  /// router already has [method] with a pattern that matches the same paths.
  void add(
    HttpMethod method,
    String path,
    RouteHandler handler, {
    List<Middleware> middleware = const [],
  }) {
    _checkOpen();
    final route = _Route(method, PathPattern.parse(path), handler, middleware);
    _checkNew(route, _routes);
    _routes.add(route);
  }

  /// The routes of this router, mounted ones included, in the order they
  /// were added.
  List<({HttpMethod method, String pattern})> get routes => [
    for (final route in _routes)
      (method: route.method, pattern: route.pattern.source),
  ];

  /// Adds a GET route; see [add].
  void get(
    String path,
    RouteHandler handler, {
    List<Middleware> middleware = const [],
  }) => add(HttpMethod.get, path, handler, middleware: middleware);

  /// Adds a POST route; see [add].
  void post(
    String path,
    RouteHandler handler, {
    List<Middleware> middleware = const [],
  }) => add(HttpMethod.post, path, handler, middleware: middleware);

  /// Adds a PUT route; see [add].
  void put(
    String path,
    RouteHandler handler, {
    List<Middleware> middleware = const [],
  }) => add(HttpMethod.put, path, handler, middleware: middleware);

  /// Adds a PATCH route; see [add].
  void patch(
    String path,
    RouteHandler handler, {
    List<Middleware> middleware = const [],
  }) => add(HttpMethod.patch, path, handler, middleware: middleware);

  /// Adds a DELETE route; see [add].
  void delete(
    String path,
    RouteHandler handler, {
    List<Middleware> middleware = const [],
  }) => add(HttpMethod.delete, path, handler, middleware: middleware);

  /// Adds a HEAD route; see [add]. GET routes do not answer HEAD by
  /// themselves.
  void head(
    String path,
    RouteHandler handler, {
    List<Middleware> middleware = const [],
  }) => add(HttpMethod.head, path, handler, middleware: middleware);

  /// Adds an OPTIONS route; see [add].
  void options(
    String path,
    RouteHandler handler, {
    List<Middleware> middleware = const [],
  }) => add(HttpMethod.options, path, handler, middleware: middleware);

  /// Wraps every route of this router in [middleware], the routes added
  /// before and after this call alike, and the routes of mounted routers
  /// too.
  ///
  /// Middleware runs in the order it was added, the first outermost. It
  /// does not run for a path no route has, nor for [onSchedule], [onEvent]
  /// and [onEmail], which take their own.
  void use(Middleware middleware) {
    _checkOpen();
    _middleware.add(middleware);
    _pipelines.clear();
  }

  /// Adds the routes [build] adds to a router of their own, under [prefix]
  /// and wrapped in the middleware [build] adds with [FunctionRouter.use].
  ///
  /// ```dart
  /// router.group('/admin', (admin) => admin
  ///   ..use(requireUser(allow: isAdmin))
  ///   ..delete('/reports/:reportId', deleteReport));
  /// ```
  void group(String prefix, void Function(FunctionRouter router) build) {
    _checkOpen();
    final child = FunctionRouter();
    build(child);
    mount(prefix, child);
  }

  /// Adds the routes of [router] under [prefix], each wrapped in the
  /// middleware of [router]. A [prefix] of `''` or `/` adds them as they
  /// are.
  ///
  /// The routes are taken as they are now, so [router] cannot change once
  /// it is mounted. It must have no [onSchedule], [onEvent], [onEmail] or
  /// [beforeSend]: those belong to the function, not to a path.
  ///
  /// When a route of [router] collides with one of this router, nothing is
  /// added and [router] stays open.
  ///
  /// ```dart
  /// router
  ///   ..mount('/v1', reportsV1)
  ///   ..mount('/v2', reportsV2);
  /// ```
  void mount(String prefix, FunctionRouter router) {
    _checkOpen();
    if (identical(router, this)) {
      throw ArgumentError('A router cannot be mounted into itself.');
    }
    if (router._schedule != null ||
        router._email != null ||
        router._events.isNotEmpty ||
        router._beforeSend.isNotEmpty) {
      throw ArgumentError(
        'A mounted router cannot handle schedules, events or email, nor have '
        'beforeSend hooks; add them to the router that handles the function.',
      );
    }
    final under = prefix.isEmpty ? null : PathPattern.parse(prefix);
    final added = <_Route>[];
    for (final route in router._routes) {
      final mounted = _Route(
        route.method,
        under == null ? route.pattern : route.pattern.under(under),
        route.handler,
        [...router._middleware, ...route.middleware],
      );
      _checkNew(mounted, [..._routes, ...added]);
      added.add(mounted);
    }
    _routes.addAll(added);
    router._mounted = true;
  }

  /// Handles the scheduled executions of the function.
  void onSchedule(
    RouteHandler handler, {
    List<Middleware> middleware = const [],
  }) {
    _checkOpen();
    if (_schedule != null) {
      throw StateError('The router already handles the schedule.');
    }
    _schedule = _Trigger(handler, middleware);
  }

  /// Handles the emails that arrive at the function's addresses, on
  /// Appwrite Cloud with the function's email trigger turned on.
  ///
  /// Appwrite sends an email as a POST to `/` with the trigger `email`;
  /// the router gives it to [handler] and never to a route, so `post('/')`
  /// does not get it. The body is `multipart/form-data`: a part `email`
  /// with the email as JSON, then a part per attachment. The headers
  /// `x-appwrite-email-id`, `x-appwrite-email-recipient` and
  /// `x-appwrite-email-domain` are in `req.context.req.headers`. See
  /// https://appwrite.io/docs/products/functions/email.
  ///
  /// Anyone who knows an address can send an email: the execute access of
  /// the function does not apply, so treat the body as untrusted. Without
  /// [onEmail], an email is answered 404 `trigger_not_handled`; Appwrite
  /// still accepts it.
  void onEmail(RouteHandler handler, {List<Middleware> middleware = const []}) {
    _checkOpen();
    if (_email != null) {
      throw StateError('The router already handles email.');
    }
    _email = _Trigger(handler, middleware);
  }

  /// Handles the executions started by an event that [pattern] matches,
  /// such as `tablesdb.*.tables.orders.rows.*.create`; `*` stands for any
  /// one part of the event name, and a pattern matches the events it is the
  /// beginning of, as the events a function subscribes to do: `users.*`
  /// matches `users.u1.create`. See [EventPattern].
  ///
  /// An event goes to the most specific pattern that matches it: the
  /// longest, then the one with fewer `*`, then the first added.
  void onEvent(
    String pattern,
    RouteHandler handler, {
    List<Middleware> middleware = const [],
  }) {
    _checkOpen();
    _events.add(
      _EventRoute(EventPattern.parse(pattern), _Trigger(handler, middleware)),
    );
  }

  /// Runs [hook] on every answer before it is sent: the answers of routes,
  /// schedules, events and email, refusals, 404, 405 and 500 alike.
  ///
  /// Hooks run in the order they were added. When one throws, the
  /// exception is logged and the answer is a 500 that no hook sees.
  ///
  /// ```dart
  /// router.beforeSend(
  ///   (req, response) => response.withHeaders({'x-frame-options': 'DENY'}),
  /// );
  /// ```
  void beforeSend(ResponseHook hook) {
    _checkOpen();
    _beforeSend.add(hook);
  }

  /// The entry point of the function: wraps [context] with
  /// [AppwriteContext.handle] and [dispatch]es it.
  ///
  /// ```dart
  /// Future<dynamic> main(dynamic context) => router.handle(context);
  /// ```
  Future<dynamic> handle(dynamic context) =>
      AppwriteContext.handle(context, dispatch);

  /// Routes the execution of [ctx] and sends the answer through `ctx.res`;
  /// returns what `ctx.res` returned, for the function to return.
  ///
  /// For a function that builds its [AppwriteContext] itself.
  Future<dynamic> dispatch(AppwriteContext ctx) async {
    final watch = Stopwatch()..start();
    final target = _resolve(ctx);
    var response = await _run(ctx, target);
    try {
      for (final hook in _beforeSend) {
        response = await hook(target.request, response);
      }
    } catch (error, stackTrace) {
      _report(ctx, target.label, error, stackTrace);
      response = _internalError.toResponse();
    }
    dynamic sent;
    try {
      sent = _send(ctx, response);
    } catch (error, stackTrace) {
      _report(ctx, target.label, error, stackTrace);
      response = _internalError.toResponse();
      sent = _send(ctx, response);
    }
    if (logRequests) {
      ctx.log(
        '${target.label} → ${response.status} in '
        '${watch.elapsedMilliseconds} ms',
      );
    }
    return sent;
  }

  _Target _resolve(AppwriteContext ctx) {
    final headers = ctx.req.headers;
    switch (headers.trigger) {
      case AppwriteTrigger.schedule:
        if (_schedule case final schedule?) {
          return _Target('schedule', schedule.run, RouteRequest(ctx));
        }
        ctx.error('The function has no onSchedule handler.');
        return _Target.refuse('schedule (no handler)', _triggerNotHandled, ctx);
      case AppwriteTrigger.event:
        final event = headers.event ?? '';
        _EventRoute? route;
        for (final candidate in _events) {
          if (!candidate.pattern.matches(event)) continue;
          // Strictly more specific only, so the first added wins a tie.
          if (route == null ||
              EventPattern.bySpecificity(candidate.pattern, route.pattern) <
                  0) {
            route = candidate;
          }
        }
        if (route == null) {
          ctx.error('No onEvent handler matches the event.');
          return _Target.refuse('event (no handler)', _triggerNotHandled, ctx);
        }
        return _Target(
          'event ${route.pattern}',
          route.trigger.run,
          RouteRequest(ctx),
        );
      case AppwriteTrigger.email:
        if (_email case final email?) {
          return _Target('email', email.run, RouteRequest(ctx));
        }
        ctx.error('The function has no onEmail handler.');
        return _Target.refuse('email (no handler)', _triggerNotHandled, ctx);
      case AppwriteTrigger.unknown:
        ctx.error(
          'The router does not know the trigger "${headers.triggerName}".',
        );
        return _Target.refuse(
          'trigger ${headers.triggerName} (not handled)',
          _triggerNotHandled,
          ctx,
        );
      case AppwriteTrigger.http:
        break;
    }

    final methodName = ctx.req.methodName.isEmpty ? 'GET' : ctx.req.methodName;
    final method = HttpMethodExtension.tryParse(methodName);
    final List<String> path;
    try {
      path = PathPattern.splitPath(ctx.req.path);
    } on FormatException {
      return _Target.refuse(
        '$methodName (malformed path)',
        const RouteError(
          400,
          type: 'bad_request',
          message: 'The path is not valid percent-encoding.',
        ),
        ctx,
      );
    }

    final matches = [
      for (final route in _routes)
        if (route.pattern.match(path) case final params?) (route, params),
    ]..sort((a, b) => PathPattern.bySpecificity(a.$1.pattern, b.$1.pattern));
    if (matches.isEmpty) {
      return _Target.refuse(
        '$methodName (no route)',
        const RouteError(
          404,
          type: 'route_not_found',
          message: 'The function has no route for this path.',
        ),
        ctx,
      );
    }
    final allowed = [
      for (final match in matches)
        if (match.$1.method == method) match,
    ];
    if (allowed.isEmpty) {
      final methods = {for (final (route, _) in matches) route.method};
      final allow = HttpMethod.values
          .where(methods.contains)
          .map((method) => method.value)
          .join(', ');
      return _Target.refuse(
        '$methodName ${matches.first.$1.pattern}',
        RouteError(
          405,
          type: 'method_not_allowed',
          message: 'The route does not take $methodName.',
          headers: {'allow': allow},
        ),
        ctx,
      );
    }
    final (route, params) = allowed.first;
    return _Target(
      '${route.method.value} ${route.pattern}',
      // Composed on first use, inside the error handling of _run.
      (req) => _pipeline(route)(req),
      RouteRequest(ctx, pattern: route.pattern.source, params: params),
    );
  }

  RouteHandler _pipeline(_Route route) => _pipelines[route] ??= _wrap([
    ..._middleware,
    ...route.middleware,
  ], route.handler);

  Future<RouteResponse> _run(AppwriteContext ctx, _Target target) async {
    try {
      final response = await target.handler(target.request);
      return switch (response.body) {
        final Stream<List<int>> body => await _started(
          ctx,
          target,
          response,
          body,
        ),
        _ => response,
      };
    } on RouteError catch (error, stackTrace) {
      if (error.status < 400 || error.status > 599) {
        _report(ctx, target.label, error, stackTrace);
        return _internalError.toResponse();
      }
      if (error.status >= 500) {
        // Appwrite marks the execution failed: say why in its errors.
        ctx.error('${target.label} refused with $error');
      }
      return error.toResponse();
    } catch (error, stackTrace) {
      _report(ctx, target.label, error, stackTrace);
      return _internalError.toResponse();
    }
  }

  /// [response] with its stream [body] at its first part, which is read
  /// here: what the stream throws before it can still be answered.
  static Future<RouteResponse> _started(
    AppwriteContext ctx,
    _Target target,
    RouteResponse response,
    Stream<List<int>> body,
  ) async {
    final parts = StreamIterator(body);
    var hasPart = await parts.moveNext();
    Stream<List<int>> rest() async* {
      try {
        while (hasPart) {
          yield parts.current;
          hasPart = await parts.moveNext();
        }
      } catch (error) {
        // The runtime logs the error itself; it does not know the route.
        ctx.error('${target.label} broke off in the middle of its answer.');
        rethrow;
      } finally {
        // The caller may have gone before the end.
        await parts.cancel();
      }
    }

    return RouteResponse.stream(
      rest(),
      status: response.status,
      headers: response.headers,
    );
  }

  static const _triggerNotHandled = RouteError(
    404,
    type: 'trigger_not_handled',
    message: 'The function does not handle this trigger.',
  );

  static const _internalError = RouteError(
    500,
    type: 'internal_error',
    message: 'Internal error',
  );

  static void _report(
    AppwriteContext ctx,
    String label,
    Object error,
    StackTrace stackTrace,
  ) => ctx.error('Unhandled error in $label: $error', '$stackTrace');

  static dynamic _send(AppwriteContext ctx, RouteResponse response) {
    final res = ctx.res;
    final headers = response.headers;
    return switch (response.type) {
      RouteResponseType.json => res.json(
        response.body,
        statusCode: response.status,
        headers: headers,
      ),
      RouteResponseType.text => res.text(
        response.body! as String,
        statusCode: response.status,
        headers: headers,
      ),
      RouteResponseType.bytes => res.binary(
        response.body! as Uint8List,
        statusCode: response.status,
        headers: headers,
      ),
      RouteResponseType.stream => res.stream(
        response.body! as Stream<List<int>>,
        statusCode: response.status,
        headers: headers,
      ),
      RouteResponseType.empty => res.empty(headers: headers),
      RouteResponseType.redirect => res.redirect(
        response.body! as String,
        statusCode: response.status,
        headers: headers,
      ),
    };
  }

  static void _checkNew(_Route route, List<_Route> existing) {
    final shape = route.pattern.shape;
    for (final other in existing) {
      if (other.method == route.method && other.pattern.shape == shape) {
        throw ArgumentError(
          'The route ${route.method.value} ${route.pattern} matches the same '
          'paths as ${other.method.value} ${other.pattern}.',
        );
      }
    }
  }

  void _checkOpen() {
    if (_mounted) {
      throw StateError(
        'This router is mounted, so it cannot change: build it completely '
        'before mounting it.',
      );
    }
  }
}

RouteHandler _wrap(List<Middleware> middleware, RouteHandler handler) =>
    middleware.reversed.fold(handler, (next, wrap) => wrap(next));

final class _Route {
  _Route(this.method, this.pattern, this.handler, List<Middleware> middleware)
    : middleware = List.unmodifiable(middleware);

  final HttpMethod method;
  final PathPattern pattern;
  final RouteHandler handler;
  final List<Middleware> middleware;
}

final class _Trigger {
  _Trigger(RouteHandler handler, List<Middleware> middleware)
    : run = _wrap(middleware, handler);

  final RouteHandler run;
}

final class _EventRoute {
  const _EventRoute(this.pattern, this.trigger);

  final EventPattern pattern;
  final _Trigger trigger;
}

/// What an execution goes to: a label for the log, a handler and the
/// request it gets.
final class _Target {
  const _Target(this.label, this.handler, this.request);

  _Target.refuse(this.label, RouteError error, AppwriteContext ctx)
    : handler = ((_) => throw error),
      request = RouteRequest(ctx);

  final String label;
  final RouteHandler handler;
  final RouteRequest request;
}
