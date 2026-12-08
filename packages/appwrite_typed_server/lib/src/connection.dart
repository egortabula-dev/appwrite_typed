import 'dart:async';

import 'package:appwrite_typed_core/internal.dart';
import 'package:dart_appwrite/dart_appwrite.dart';

/// Whether [error] means the server could not be reached at all: no network,
/// no DNS, a refused or broken connection, a timeout.
///
/// The SDK keeps only the text of the original error of a failed request,
/// in an `AppwriteException` without a status code; this reads that text.
/// An answer of the server with any status code is never this.
bool isNoConnection(Object error) => switch (error) {
  AppwriteException(code: null, :final message?) => isNoConnectionMessage(
    message,
  ),
  TimeoutException() => true,
  _ => false,
};

/// What an error of the SDK says about the answer it was made from.
extension ServerAnswer on AppwriteException {
  /// The status code, when this is an answer of the server that says the
  /// server failed: 500 or above, other than 501. Otherwise null.
  ///
  /// 501 is left out: with it the server says it does not do what was asked
  /// at all, and that is not a failure to wait out. An answer of the server
  /// always carries its body, so this reads the code only next to one.
  ///
  /// Nullable to be read in a pattern:
  /// `AppwriteException(serverErrorCode: final code?)`.
  int? get serverErrorCode => switch (this) {
    AppwriteException(:final code?, response: _?)
        when code >= 500 && code != 501 =>
      code,
    _ => null,
  };
}
