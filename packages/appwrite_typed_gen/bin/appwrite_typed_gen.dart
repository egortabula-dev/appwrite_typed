import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/terminal.dart';

Future<void> main(List<String> arguments) async {
  final terminal = Terminal();
  exitCode = await runAwgen(
    arguments,
    out: stdout,
    err: stderr,
    environment: Platform.environment,
    color:
        stderr.supportsAnsiEscapes &&
        !Platform.environment.containsKey('NO_COLOR'),
    ask: Terminal.isThere ? terminal.ask : null,
  );
  await terminal.close();
}
