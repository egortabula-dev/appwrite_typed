import 'dart:io';
import 'dart:typed_data';

/// The bytes of the file at [path] from [start] up to [end].
Future<Uint8List> readFilePart(String path, int start, int end) async {
  final file = await File(path).open();
  try {
    await file.setPosition(start);
    return await file.read(end - start);
  } finally {
    await file.close();
  }
}
