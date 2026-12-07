import 'dart:async';
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/realtime_socket_stub.dart'
    if (dart.library.js_interop) 'package:appwrite_typed/src/realtime_socket_web.dart'
    if (dart.library.io) 'package:appwrite_typed/src/realtime_socket_io.dart';
import 'package:fpdart/fpdart.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// How long the server has to answer a ping, or to say anything on a new
/// connection, before the connection is taken for dead. The SDK pings every
/// 20 seconds and never checks the answer, so a connection that died without
/// closing would stay open forever.
const _answerDeadline = Duration(seconds: 15);

/// How long after a reconnect the server has to confirm the subscriptions.
/// Without the confirmation, the connection counts as back anyway.
const _confirmDeadline = Duration(seconds: 5);

/// How long after the connection is lost the SDK has to start connecting
/// again. After the last subscription of a [Realtime] is closed, the SDK
/// does not reconnect after the next break: then it is nudged.
const _stallDeadline = Duration(seconds: 3);

/// How often a nudge that did not make the SDK connect is repeated.
const _stallRepeat = Duration(seconds: 15);

/// The close code of a server that refused the client. The SDK does not
/// reconnect after it, and neither does the link.
const _policyViolation = 1008;

/// The frame the SDK pings with.
const _ping = '{"type":"ping"}';

final _socketError = RegExp(
  'SocketException|WebSocketException|WebSocketChannelException|'
  'HandshakeException|TlsException|HttpException|'
  'Connection (refused|reset|closed)|Failed host lookup|'
  'Network is unreachable|Broken pipe|Software caused connection abort',
);

/// Whether [error], given by a realtime subscription, means the connection
/// was lost rather than that something went wrong.
///
/// Part of the machinery of the streams; not exported from the package.
bool isLostConnection(Object error) =>
    error is TimeoutException ||
    error is WebSocketChannelException ||
    _socketError.hasMatch('$error');

/// The connection of one [Realtime], as the streams watching through it see
/// it: when it is lost, and when it is back with the subscriptions in place.
///
/// The SDK reconnects by itself and tells nobody. Events of the gap are not
/// sent again, so a stream has to tell its listener to read again. The SDK
/// opens its sockets through a factory it lets replace; the link puts its own
/// in front, which watches the sockets as they open, end and resubscribe.
///
/// Part of the machinery of the streams; not exported from the package.
final class RealtimeLink {
  RealtimeLink._();

  static final _links = Expando<RealtimeLink>();

  /// The link of [realtime], made on the first call. None for a [Realtime]
  /// that is not the one of the SDK, such as a mock.
  ///
  /// A factory the app gives the SDK after this is put behind the link on
  /// the next call.
  static Option<RealtimeLink> of(Realtime realtime) =>
      socketFactorySlotOf(realtime).map((slot) {
        final link = _links[realtime] ??= RealtimeLink._();
        final current = slot.read();
        if (!identical(current, link._factory)) {
          link._inner = current;
          slot.write(link._factory);
        }
        return link;
      });

  late final SocketFactory _factory = _open;
  late SocketFactory _inner;

  final _watches = <LinkWatch>{};
  _TappedChannel? _current;
  Object? _lastSocketError;

  /// A socket ended, or failed to open, and the subscriptions are not back.
  bool _isLost = false;

  Timer? _confirm;
  Timer? _stall;

  /// The sockets being opened, which the SDK does not listen to yet.
  int _opening = 0;
  Completer<void>? _settled;

  /// Whether the SDK is opening a socket. `Realtime.disconnect` does not
  /// close one it is still opening: it opens, and stays open.
  bool get isOpening => _opening > 0;

  /// Completes once no socket is being opened: the SDK listens to each,
  /// or failed to open it.
  Future<void> settled() => _opening == 0
      ? Future<void>.value()
      : (_settled ??= Completer<void>()).future;

  void _openingDone() {
    if (_opening == 0) return;
    _opening--;
    if (_opening > 0) return;
    _settled?.complete();
    _settled = null;
  }

  /// Starts telling [onLost] when the connection is lost and [onBack] when
  /// it is back, until the watch is left. [revive] makes the SDK try to
  /// connect again.
  ///
  /// [onAnswer] gets every answer of the server that is not about a
  /// subscription: a `response` to something else, such as a presence, and
  /// an `error`, as the decoded frame. [onConfirmed] is told once, when the
  /// server has confirmed a subscription sent after the watch joined: the
  /// confirmations of the subscriptions sent before do not count.
  ///
  /// Joining while the connection is lost calls [onLost] at once.
  LinkWatch join({
    required void Function() onLost,
    required void Function() onBack,
    required void Function() revive,
    void Function(Map<String, dynamic> frame)? onAnswer,
    void Function()? onConfirmed,
  }) {
    final watch = LinkWatch._(
      this,
      onLost,
      onBack,
      revive,
      onAnswer,
      onConfirmed,
    );
    _watches.add(watch);
    // The SDK opens a socket for the new subscription by itself.
    if (_isLost) onLost();
    return watch;
  }

  /// Whether [error] is the one the socket ended with. The SDK passes it on
  /// to every subscription; the watches have been told already.
  bool isSocketError(Object error) => identical(error, _lastSocketError);

  Future<WebSocketChannel> _open(Uri uri) async {
    // The SDK is connecting; if this fails, it tries again by itself.
    _stall?.cancel();
    _opening++;
    final WebSocketChannel inner;
    try {
      inner = await _inner(uri);
    } on Object {
      _openingDone();
      _lost();
      rethrow;
    }
    return _current = _TappedChannel(inner, this);
  }

  /// A subscribe frame went out on [from]: the watches waiting for a
  /// confirmation wait for the answer to it.
  void _subscribing(_TappedChannel from) {
    if (!identical(from, _current)) return;
    from.subscribesSent++;
    for (final watch in _watches) {
      if (watch._onConfirmed == null || watch._isConfirmed) continue;
      if (identical(watch._awaitsOn, from)) continue;
      watch
        .._awaitsOn = from
        .._awaitsAnswer = from.subscribesSent;
    }
  }

  void _frame(_TappedChannel from, String frame) {
    if (!identical(from, _current)) return;
    final decoded = _maybeAnswer(frame) ? _decoded(frame) : null;
    final type = switch (decoded) {
      {'type': final String type} => type,
      _ => null,
    };
    final confirms =
        type == 'response' &&
        decoded is Map &&
        decoded['data'] is Map &&
        (decoded['data'] as Map)['to'] == 'subscribe';
    if (confirms) {
      // The server answers the subscribe frames of a socket in order.
      final answered = ++from.subscribesAnswered;
      for (final watch in _watches.toList()) {
        if (watch._isConfirmed || !identical(watch._awaitsOn, from)) continue;
        if (answered < watch._awaitsAnswer) continue;
        watch._isConfirmed = true;
        watch._onConfirmed?.call();
      }
    }
    if (type == 'error' || (type == 'response' && !confirms)) {
      if (decoded case final Map<String, dynamic> answer) {
        for (final watch in _watches.toList()) {
          watch._onAnswer?.call(answer);
        }
      }
    }
    if (!_isLost) return;
    switch (type) {
      case 'connected':
        // The SDK has sent the subscriptions again; they count once the
        // server confirms them.
        _confirm?.cancel();
        _confirm = Timer(_confirmDeadline, _back);
      case 'response' when confirms:
        _back();
    }
  }

  void _ended(_TappedChannel from, [Object? error]) {
    if (!identical(from, _current)) return;
    if (error != null) _lastSocketError = error;
    if (from.closeCode == _policyViolation) {
      // The server refused the client, and the streams were told so. It is
      // not a lost connection: nothing will make it again.
      _current = null;
      _isLost = false;
      _confirm?.cancel();
      _stall?.cancel();
      return;
    }
    _lost();
  }

  /// The SDK stopped listening to [from]: it closed the connection, or is
  /// opening another one.
  void _released(_TappedChannel from) {
    if (!identical(from, _current)) return;
    if (_watches.isEmpty) {
      _idle();
    } else {
      _lost();
    }
  }

  /// Nobody watches: whatever the connection does next is news to nobody.
  void _idle() {
    _current = null;
    _isLost = false;
    _confirm?.cancel();
    _stall?.cancel();
  }

  void _lost() {
    _confirm?.cancel();
    if (_isLost) return;
    _isLost = true;
    for (final watch in _watches.toList()) {
      watch._onLost();
    }
    _watchStall(_stallDeadline);
  }

  void _back() {
    _confirm?.cancel();
    _stall?.cancel();
    if (!_isLost) return;
    _isLost = false;
    for (final watch in _watches.toList()) {
      watch._onBack();
    }
  }

  /// Nudges the SDK when it has not started to connect after [deadline].
  ///
  /// Once it has, it keeps trying by itself, with its own pauses; nudging it
  /// then would start another round of tries.
  void _watchStall(Duration deadline) {
    _stall?.cancel();
    if (_watches.isEmpty) return;
    _stall = Timer(deadline, () {
      if (!_isLost || _watches.isEmpty) return;
      _watches.first._revive();
      _watchStall(_stallRepeat);
    });
  }

  void _leave(LinkWatch watch) {
    _watches.remove(watch);
    // A stream that comes later asks for a connection of its own, and is
    // told if it fails.
    if (_watches.isEmpty) _idle();
  }
}

/// One stream watching the connection of a [RealtimeLink].
///
/// Part of the machinery of the streams; not exported from the package.
final class LinkWatch {
  LinkWatch._(
    this._link,
    this._onLost,
    this._onBack,
    this._revive,
    this._onAnswer,
    this._onConfirmed,
  );

  final RealtimeLink _link;
  final void Function() _onLost;
  final void Function() _onBack;
  final void Function() _revive;
  final void Function(Map<String, dynamic> frame)? _onAnswer;
  final void Function()? _onConfirmed;

  /// The socket whose answer to a subscribe frame confirms this watch, and
  /// the number of that answer.
  _TappedChannel? _awaitsOn;
  int _awaitsAnswer = 0;
  bool _isConfirmed = false;

  /// Stops telling this watch anything.
  void leave() => _link._leave(this);
}

/// Whether [frame] may be one the link reads: events, the most of the
/// frames, are not decoded twice.
bool _maybeAnswer(String frame) =>
    frame.contains('"connected"') ||
    frame.contains('"response"') ||
    frame.contains('"error"');

Object? _decoded(String frame) {
  try {
    return jsonDecode(frame);
  } on FormatException {
    return null;
  }
}

/// A socket of the SDK as the link sees it.
final class _TappedChannel
    with StreamChannelMixin<dynamic>
    implements WebSocketChannel {
  _TappedChannel(this._inner, this._link) {
    _out = StreamController<dynamic>(
      onListen: _listen,
      onCancel: _cancel,
    );
    sink = _TappedSink(_inner.sink, this);
  }

  final WebSocketChannel _inner;
  final RealtimeLink _link;
  late final StreamController<dynamic> _out;
  StreamSubscription<dynamic>? _frames;
  Timer? _answer;

  /// The subscribe frames sent on this socket, and the ones answered.
  int subscribesSent = 0;
  int subscribesAnswered = 0;
  bool _isEnded = false;

  @override
  Stream<dynamic> get stream => _out.stream;

  @override
  late final WebSocketSink sink;

  /// A socket that ended without a close frame has no code of its own. The
  /// SDK takes such a socket for open and does not reconnect, so it gets
  /// one: 1006, a connection closed abnormally.
  @override
  int? get closeCode => _inner.closeCode ?? (_isEnded ? 1006 : null);

  @override
  String? get closeReason => _inner.closeReason;

  @override
  String? get protocol => _inner.protocol;

  @override
  Future<void> get ready => _inner.ready;

  void _listen() {
    _link._openingDone();
    // A new connection says `connected` first; one that says nothing is
    // dead too.
    _awaitAnswer();
    _frames = _inner.stream.listen(
      (frame) {
        _answer?.cancel();
        _out.add(frame);
        if (frame is String) _link._frame(this, frame);
      },
      onError: (Object error, StackTrace stackTrace) {
        _end(error);
        _out.addError(error, stackTrace);
      },
      onDone: () {
        _end();
        unawaited(_out.close());
      },
    );
  }

  // Not async: a stream tells its listener it is done only once this has
  // finished, and the SDK reconnects when it is told.
  void _cancel() {
    _isEnded = true;
    _answer?.cancel();
    _link._released(this);
    unawaited(_frames?.cancel());
  }

  void _end([Object? error]) {
    _isEnded = true;
    _answer?.cancel();
    _link._ended(this, error);
  }

  void _awaitAnswer() {
    if (_isEnded) return;
    _answer?.cancel();
    _answer = Timer(_answerDeadline, () {
      if (_isEnded) return;
      _end();
      unawaited(_frames?.cancel());
      // The connection is dead: whatever closing it gives is of no use.
      _inner.sink.close().ignore();
      unawaited(_out.close());
    });
  }
}

final class _TappedSink implements WebSocketSink {
  _TappedSink(this._inner, this._channel);

  final WebSocketSink _inner;
  final _TappedChannel _channel;

  @override
  void add(dynamic data) {
    if (data == _ping) _channel._awaitAnswer();
    if (data is String && data.startsWith('{"type":"subscribe"')) {
      _channel._link._subscribing(_channel);
    }
    _inner.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _inner.addError(error, stackTrace);

  @override
  Future<void> addStream(Stream<dynamic> stream) => _inner.addStream(stream);

  @override
  Future<void> close([int? closeCode, String? closeReason]) =>
      _inner.close(closeCode, closeReason);

  @override
  Future<void> get done => _inner.done;
}
