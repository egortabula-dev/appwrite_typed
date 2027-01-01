import 'dart:async';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/terminal.dart';

Future<void> main(List<String> arguments) async {
  await runZonedGuarded(() => _run(arguments), (error, stack) {
    // Whoever read the output has closed it, as `awgen ... | head` does:
    // there is nobody to tell anything more.
    if (error is FileSystemException &&
        error.osError?.errorCode == _brokenPipe) {
      exit(0);
    }
    Error.throwWithStackTrace(error, stack);
  });
}

/// `EPIPE`, on Linux and macOS.
const _brokenPipe = 32;

Future<void> _run(List<String> arguments) async {
  final terminal = Terminal();
  final mayColor = !Platform.environment.containsKey('NO_COLOR');
  exitCode = await runAwgen(
    arguments,
    out: stdout,
    err: stderr,
    environment: Platform.environment,
    color: mayColor && stderr.supportsAnsiEscapes,
    colorOut: mayColor && stdout.supportsAnsiEscapes,
    ask: Terminal.isThere ? terminal.ask : null,
  );
  await terminal.close();
}
