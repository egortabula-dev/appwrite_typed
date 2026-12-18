import 'dart:convert';

/// One event of a `text/event-stream` answer, which a browser reads with
/// `EventSource` and any client reads line by line.
///
/// ```dart
/// return ctx.res.events(
///   words.map((word) => ServerEvent(jsonEncode({'word': word}))),
/// );
/// ```
final class ServerEvent {
  /// An event that carries [data], which may take several lines.
  ///
  /// Throws [ArgumentError] when [event] or [id] holds a line break: it
  /// would end the field and start another.
  ServerEvent(this.data, {this.event, this.id}) {
    for (final (name, value) in [('event', event), ('id', id)]) {
      if (value != null && value.contains(_lineBreak)) {
        throw ArgumentError.value(value, name, 'must not have a line break');
      }
    }
  }

  static final _lineBreak = RegExp(r'\r\n|\r|\n');

  /// What the event carries.
  final String data;

  /// The name of the event; null for the default one, `message`.
  final String? event;

  /// The id of the event, which a browser sends back in `last-event-id`
  /// when it connects again.
  final String? id;

  /// The event as it goes out, with the empty line that ends it.
  String encode() => [
    if (event != null) 'event: $event\n',
    if (id != null) 'id: $id\n',
    for (final line in data.split(_lineBreak)) 'data: $line\n',
    '\n',
  ].join();

  /// The events of [text], the body of a `text/event-stream` answer. An
  /// event the text breaks off in is left out, as a browser leaves it out.
  static List<ServerEvent> parse(String text) {
    final events = <ServerEvent>[];
    var data = <String>[];
    String? event;
    String? id;
    // What follows the last line break is not a line yet.
    final lines = text.split(_lineBreak)..removeLast();
    for (final line in lines) {
      if (line.isEmpty) {
        if (data.isNotEmpty) {
          events.add(ServerEvent(data.join('\n'), event: event, id: id));
        }
        data = [];
        event = null;
        id = null;
        continue;
      }
      final colon = line.indexOf(':');
      final name = colon < 0 ? line : line.substring(0, colon);
      final rest = colon < 0 ? '' : line.substring(colon + 1);
      final value = rest.startsWith(' ') ? rest.substring(1) : rest;
      switch (name) {
        case 'data':
          data.add(value);
        case 'event':
          event = value;
        case 'id':
          id = value;
      }
    }
    return events;
  }

  @override
  String toString() =>
      'ServerEvent(${jsonEncode({'event': ?event, 'id': ?id, 'data': data})})';
}
