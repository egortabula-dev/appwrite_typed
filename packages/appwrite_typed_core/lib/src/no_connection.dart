/// What the SDKs write in place of an error when a request got no answer:
/// they keep only the text of the original error.
final _noConnection = RegExp(
  'SocketException|ClientException|HandshakeException|TimeoutException|'
  'Failed host lookup|Connection (refused|reset|closed)|'
  'Network is unreachable|XMLHttpRequest error|Failed to fetch',
);

/// Whether [message], the text of an SDK error that carries no status code,
/// says the server could not be reached: no network, no DNS, a refused or
/// broken connection, a timeout.
///
/// The SDKs do not keep the original error of a failed request. They turn it
/// into an `AppwriteException` with no status code and the text of the
/// original, so a check like `error is SocketException` never works on what
/// they throw. Each package that uses an SDK reads that text through this.
bool isNoConnectionMessage(String message) => _noConnection.hasMatch(message);
