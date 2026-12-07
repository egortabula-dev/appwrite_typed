import 'package:appwrite/appwrite.dart';
import 'package:appwrite/realtime_io.dart';
import 'package:appwrite_typed/src/realtime_socket_stub.dart';
import 'package:fpdart/fpdart.dart';

export 'package:appwrite_typed/src/realtime_socket_stub.dart'
    show SocketFactory, SocketFactorySlot;

/// The factory of [realtime], when it is the realtime of the SDK on a
/// platform with `dart:io`. A mock has none.
///
/// Part of the machinery of the streams; not exported from the package.
Option<SocketFactorySlot> socketFactorySlotOf(Realtime realtime) =>
    switch (realtime) {
      final RealtimeIO io => Option.of((
        read: () => io.getWebSocket,
        write: (factory) => io.getWebSocket = factory,
      )),
      _ => const Option.none(),
    };
