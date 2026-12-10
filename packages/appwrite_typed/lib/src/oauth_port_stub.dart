/// A port of the loopback address nobody listens on. Only the platforms
/// with `dart:io` have one.
Future<int> freeLoopbackPort() =>
    throw UnsupportedError('No loopback port on this platform.');
