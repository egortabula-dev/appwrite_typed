import 'package:appwrite/appwrite.dart';
import 'package:appwrite/realtime_browser.dart';
import 'package:appwrite_typed/src/realtime_socket_stub.dart';
import 'package:fpdart/fpdart.dart';

export 'package:appwrite_typed/src/realtime_socket_stub.dart'
    show SocketFactory, SocketFactorySlot;

/// The factory of [realtime], when it is the realtime of the SDK in a
/// browser. A mock has none.
///
/// Part of the machinery of the streams; not exported from the package.
Option<SocketFactorySlot> socketFactorySlotOf(Realtime realtime) =>
    switch (realtime) {
      final RealtimeBrowser browser => Option.of((
        read: () => browser.getWebSocket,
        write: (factory) => browser.getWebSocket = factory,
      )),
      _ => const Option.none(),
    };
