import 'dart:io';

/// A port of the loopback address nobody listens on, for the browser to
/// come back to.
Future<int> freeLoopbackPort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}
