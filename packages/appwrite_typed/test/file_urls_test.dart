import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockClient extends Mock implements Client {}

void main() {
  final client = _MockClient();
  when(() => client.endPoint).thenReturn('https://example.com/v1');
  when(() => client.config).thenReturn({'project': 'my-project'});

  Uri url(
    FileLink link, {
    ImagePreview preview = const ImagePreview(),
    Option<String> token = const Option.none(),
    String fileId = 'f1',
  }) => fileUrl(
    client: client,
    bucketId: 'avatars',
    fileId: fileId,
    link: link,
    preview: preview,
    token: token,
  );

  group('fileUrl', () {
    test('builds the view link from the endpoint and the project', () {
      // Act
      final result = url(FileLink.view);

      // Assert
      expect(
        '$result',
        'https://example.com/v1/storage/buckets/avatars/files/f1/view'
            '?project=my-project',
      );
    });

    test('builds the download link', () {
      // Act
      final result = url(FileLink.download);

      // Assert
      expect(result.path, '/v1/storage/buckets/avatars/files/f1/download');
      expect(result.queryParameters, {'project': 'my-project'});
    });

    test('adds the preview settings to a preview link', () {
      // Act
      final result = url(
        FileLink.preview,
        preview: const ImagePreview(
          width: Option.of(200),
          height: Option.of(100),
          gravity: Option.of(ImageGravity.topLeft),
          quality: Option.of(80),
          opacity: Option.of(0.5),
          output: Option.of(ImageFormat.webp),
        ),
      );

      // Assert
      expect(result.path, '/v1/storage/buckets/avatars/files/f1/preview');
      expect(result.queryParameters, {
        'project': 'my-project',
        'width': '200',
        'height': '100',
        'gravity': 'top-left',
        'quality': '80',
        'opacity': '0.5',
        'output': 'webp',
      });
    });

    test('leaves the preview settings out of the other links', () {
      // Act
      final result = url(
        FileLink.view,
        preview: const ImagePreview(width: Option.of(200)),
      );

      // Assert
      expect(result.queryParameters, {'project': 'my-project'});
    });

    test('adds a file token', () {
      // Act
      final result = url(FileLink.view, token: const Option.of('secret'));

      // Assert
      expect(result.queryParameters, {
        'project': 'my-project',
        'token': 'secret',
      });
    });

    test('escapes an id that is not safe in a path', () {
      // Act
      final result = url(FileLink.view, fileId: 'a b/c');

      // Assert
      expect(
        result.path,
        '/v1/storage/buckets/avatars/files/a%20b%2Fc/view',
      );
    });
  });
}
