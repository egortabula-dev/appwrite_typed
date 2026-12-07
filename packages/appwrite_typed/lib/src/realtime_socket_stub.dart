import 'package:appwrite/appwrite.dart';
import 'package:fpdart/fpdart.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// What opens the sockets of a [Realtime].
typedef SocketFactory = Future<WebSocketChannel> Function(Uri uri);

/// Reads and replaces the [SocketFactory] of one [Realtime].
typedef SocketFactorySlot = ({
  SocketFactory Function() read,
  void Function(SocketFactory factory) write,
});

/// The factory of [realtime], when it is one of the SDK. On a platform the
/// SDK has no realtime for, there is none.
///
/// Part of the machinery of the streams; not exported from the package.
Option<SocketFactorySlot> socketFactorySlotOf(Realtime realtime) =>
    const Option.none();
