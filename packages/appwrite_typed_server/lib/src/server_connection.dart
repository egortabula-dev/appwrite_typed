import 'dart:io';

import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';

/// Why [AppwriteServer] could not be set up: what the function was not
/// given.
sealed class ServerSetupFailure implements Exception {
  const ServerSetupFailure();
}

/// `APPWRITE_FUNCTION_API_ENDPOINT` is not set: the code does not run in a
/// function of Appwrite, or was not given the environment of one.
final class MissingEndpoint extends ServerSetupFailure {
  /// Creates a [MissingEndpoint].
  const MissingEndpoint();

  @override
  String toString() =>
      'MissingEndpoint: APPWRITE_FUNCTION_API_ENDPOINT is not set';
}

/// `APPWRITE_FUNCTION_PROJECT_ID` is not set: the code does not run in a
/// function of Appwrite, or was not given the environment of one.
final class MissingProject extends ServerSetupFailure {
  /// Creates a [MissingProject].
  const MissingProject();

  @override
  String toString() =>
      'MissingProject: APPWRITE_FUNCTION_PROJECT_ID is not set';
}

/// The execution came without a key: the request has no `x-appwrite-key`
/// header. Appwrite gives one to every execution.
final class MissingKey extends ServerSetupFailure {
  /// Creates a [MissingKey].
  const MissingKey();

  @override
  String toString() => 'MissingKey: the execution has no x-appwrite-key';
}

/// The connections of one execution of a function to its Appwrite server.
///
/// Appwrite runs a function with the endpoint and the project in its
/// environment, and gives every execution a key with the scopes of the
/// function, in the header `x-appwrite-key`. When a signed in user called
/// it, the header `x-appwrite-user-jwt` holds a token of that user.
///
/// The key is made for one execution and ends with it, so a connection is
/// made for each execution and is not kept between them.
///
/// Outside a function, [AppwriteServer.connect] takes the server, the
/// project and a key of the project as they are.
final class AppwriteServer {
  AppwriteServer._(this.client, this.asUser);

  /// Connects to [project] on the server at [endpoint] with [apiKey] and,
  /// when there is one, [userJwt]: for a backend that is not a function of
  /// Appwrite. [selfSigned] accepts a certificate the server signed itself,
  /// as a self-hosted server in development may have.
  factory AppwriteServer.connect({
    required String endpoint,
    required String project,
    required String apiKey,
    Option<String> userJwt = const None(),
    bool selfSigned = false,
  }) {
    Client open() => Client()
        .setEndpoint(endpoint)
        .setProject(project)
        .setSelfSigned(status: selfSigned);
    return AppwriteServer._(
      open().setKey(apiKey),
      userJwt.filter((jwt) => jwt.isNotEmpty).map((jwt) => open().setJWT(jwt)),
    );
  }

  /// Connects with [apiKey] and, when there is one, [userJwt], to the server
  /// [environment] names: `APPWRITE_FUNCTION_API_ENDPOINT` and
  /// `APPWRITE_FUNCTION_PROJECT_ID`. The environment is the one of the
  /// process unless it is given. [selfSigned] is as in
  /// [AppwriteServer.connect].
  static Either<ServerSetupFailure, AppwriteServer> forExecution({
    required String apiKey,
    Option<String> userJwt = const None(),
    Map<String, String>? environment,
    bool selfSigned = false,
  }) {
    final env = environment ?? Platform.environment;
    String? read(String name) => switch (env[name]) {
      final value? when value.isNotEmpty => value,
      _ => null,
    };
    final endpoint = read('APPWRITE_FUNCTION_API_ENDPOINT');
    final project = read('APPWRITE_FUNCTION_PROJECT_ID');
    if (endpoint == null) return const Left(MissingEndpoint());
    if (project == null) return const Left(MissingProject());
    if (apiKey.isEmpty) return const Left(MissingKey());
    return Right(
      AppwriteServer.connect(
        endpoint: endpoint,
        project: project,
        apiKey: apiKey,
        userJwt: userJwt,
        selfSigned: selfSigned,
      ),
    );
  }

  /// Connects with the key and the token of the user in [headers], the
  /// headers of the request of an execution, to the server [environment]
  /// names. Header names are read in any case. [selfSigned] is as in
  /// [AppwriteServer.connect].
  static Either<ServerSetupFailure, AppwriteServer> fromHeaders(
    Map<String, Object?> headers, {
    Map<String, String>? environment,
    bool selfSigned = false,
  }) {
    final lower = {
      for (final MapEntry(:key, :value) in headers.entries)
        if (value is String) key.toLowerCase(): value,
    };
    return forExecution(
      apiKey: lower['x-appwrite-key'] ?? '',
      userJwt: Option.fromNullable(lower['x-appwrite-user-jwt']),
      environment: environment,
      selfSigned: selfSigned,
    );
  }

  /// Acts with the key of the execution: as the function, with its scopes,
  /// past the permissions of rows and files.
  final Client client;

  /// Acts as the user who called the function, within that user's
  /// permissions, or `None` when nobody signed in called it: the function
  /// was called by a key, by a schedule or by an event.
  final Option<Client> asUser;
}
