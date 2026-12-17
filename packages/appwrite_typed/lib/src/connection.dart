import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed_core/internal.dart';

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
  /// at all, as when a way of signing in is turned off, and that is not a
  /// failure to wait out.
  ///
  /// The SDK makes errors of its own with such a code and no answer behind
  /// them: a sign-in through the browser that came back without a session
  /// is a 500 to it. An answer of the server always carries its body, so
  /// this reads the code only next to one.
  ///
  /// Nullable to be read in a pattern:
  /// `AppwriteException(serverErrorCode: final code?)`.
  int? get serverErrorCode => switch (this) {
    AppwriteException(:final code?, response: _?)
        when code >= 500 && code != 501 =>
      code,
    _ => null,
  };

  /// Whether the server answers that the row the request names is not
  /// there: it has no row with the id, or the id is not one a row can have.
  ///
  /// An id of the wrong format comes back as a 400 with
  /// `general_argument_invalid`, not as `row_not_found`. No row can have
  /// it, so a read or a change of a row by such an id finds nothing, as
  /// with any other id the table does not have: a token that is sometimes
  /// an id and sometimes not is told apart from a failure without reading
  /// the status code.
  ///
  /// To be read in a pattern: `AppwriteException(isNoSuchRow: true)`.
  bool get isNoSuchRow => switch (this) {
    AppwriteException(type: 'row_not_found' || 'document_not_found') => true,
    AppwriteException(
      code: 400,
      type: 'general_argument_invalid',
      :final message?,
    ) =>
      isInvalidRowIdMessage(message),
    _ => false,
  };
}
