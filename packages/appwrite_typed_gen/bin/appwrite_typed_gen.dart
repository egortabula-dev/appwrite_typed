import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';

Future<void> main(List<String> arguments) async {
  exitCode = await runAwgen(
    arguments,
    out: stdout,
    err: stderr,
    environment: Platform.environment,
    color:
        stderr.supportsAnsiEscapes &&
        !Platform.environment.containsKey('NO_COLOR'),
  );
}
