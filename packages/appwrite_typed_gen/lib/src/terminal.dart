import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// The person at the terminal the command was started in.
final class Terminal {
  /// Whether there is a person to ask: the question is seen and the answer
  /// is typed.
  static bool get isThere =>
      stdioType(stdin) == StdioType.terminal &&
      stdioType(stdout) == StdioType.terminal;

  late final StreamIterator<String> _lines = StreamIterator(
    stdin.transform(systemEncoding.decoder).transform(const LineSplitter()),
  );
  var _isOpen = false;

  /// Prints [question] and returns the line typed in answer, or null when
  /// the input has ended.
  Future<String?> ask(String question, {bool isSecret = false}) async {
    _isOpen = true;
    stdout.write(question);
    if (!isSecret) return _next();
    // The terminal outlives the command: what is turned off for the answer
    // is turned on again, also when the command is stopped instead.
    final stopped = ProcessSignal.sigint.watch().listen((_) {
      stdin.echoMode = true;
      stdout.writeln();
      exit(130);
    });
    stdin.echoMode = false;
    try {
      return await _next();
    } finally {
      stdin.echoMode = true;
      stdout.writeln();
      await stopped.cancel();
    }
  }

  Future<String?> _next() async =>
      await _lines.moveNext() ? _lines.current : null;

  /// Stops reading: the process does not end while it reads.
  Future<void> close() async {
    if (_isOpen) await _lines.cancel();
  }
}
