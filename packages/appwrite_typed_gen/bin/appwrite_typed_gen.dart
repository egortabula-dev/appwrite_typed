import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/terminal.dart';

Future<void> main(List<String> arguments) async {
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
