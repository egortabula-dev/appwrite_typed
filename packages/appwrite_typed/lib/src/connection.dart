import 'dart:async';

import 'package:appwrite/appwrite.dart';

final _noConnection = RegExp(
  'SocketException|ClientException|HandshakeException|TimeoutException|'
  'Failed host lookup|Connection (refused|reset|closed)|'
  'Network is unreachable|XMLHttpRequest error|Failed to fetch',
);

/// Whether [error] means the server could not be reached at all: no network,
/// no DNS, a refused or broken connection, a timeout.
///
/// The SDK does not keep the original error of a failed request. It turns it
/// into an `AppwriteException` that has no status code and only the text of
/// the original, so a check like `error is SocketException` never works on
/// what the SDK throws. This reads that text, in the one place that has to.
///
/// It cannot tell a user without internet from a server that is down: all
/// the client knows is that no answer came. An answer of the server with any
/// status code is never this.
bool isNoConnection(Object error) => switch (error) {
  AppwriteException(code: null, :final message?) => _noConnection.hasMatch(
    message,
  ),
  TimeoutException() => true,
  _ => false,
};
