import 'dart:typed_data';

/// The bytes of the file at [path] from [start] up to [end]. Only the
/// platforms with `dart:io` have files.
Future<Uint8List> readFilePart(String path, int start, int end) =>
    throw UnsupportedError('No files on this platform.');
