import 'dart:async';
import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite/src/enums.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockClient extends Mock implements Client {}

class _Observer extends ClientObserver {
  final calls = <String>[];

  @override
  void onCall(ClientCall call) => calls.add('$call');
}

void main() {
  late _MockClient client;
  late AvatarsClient avatars;

  setUpAll(() {
    registerFallbackValue(HttpMethod.get);
    registerFallbackValue(ResponseType.bytes);
  });

  setUp(() {
    client = _MockClient();
    when(() => client.endPoint).thenReturn('https://example.com/v1');
    when(() => client.config).thenReturn({'project': 'shop'});
    avatars = AvatarsClient(avatars: Avatars(client));
  });

  void answer(Object Function() respond) => when(
    () => client.call(
      any(),
      path: any(named: 'path'),
      params: any(named: 'params'),
      headers: any(named: 'headers'),
      responseType: any(named: 'responseType'),
    ),
  ).thenAnswer((_) async => respond() as Response<dynamic>);

  ({String path, Map<String, dynamic> params}) sent() {
    final captured = verify(
      () => client.call(
        HttpMethod.get,
        path: captureAny(named: 'path'),
        params: captureAny(named: 'params'),
        headers: any(named: 'headers'),
        responseType: ResponseType.bytes,
      ),
    ).captured;
    return (
      path: captured[0] as String,
      params: captured[1] as Map<String, dynamic>,
    );
  }

  FlagImage flag(
    String code, {
    Option<int> width = const Option.none(),
    Option<int> height = const Option.none(),
    Option<int> quality = const Option.none(),
  }) => FlagImage.of(
    CountryCode(code),
    width: width,
    height: height,
    quality: quality,
  ).getOrElse(() => fail('no flag'));

  group('FlagImage.of', () {
    test('has a flag for a country the server has one for, in any case', () {
      // Act
      final flags = [
        FlagImage.of(const CountryCode('RU')),
        FlagImage.of(
          const CountryCode('de'),
        ),
      ];

      // Assert
      expect(flags.map((flag) => flag.map((image) => image.flag)), [
        const Some(Flag.russia),
        const Some(Flag.germany),
      ]);
    });

    test('has none for the countries the server has no flag for', () {
      // Act
      final flags = ['HK', 'PS', 'TW', 'XX'].map(
        (code) => FlagImage.of(CountryCode(code)),
      );

      // Assert
      expect(flags, everyElement(const Option<FlagImage>.none()));
    });
  });

  group('url', () {
    test('points at the image in the project, with its settings', () {
      // Act
      final urls = [
        avatars.url(flag('RU')),
        avatars.url(
          flag(
            'RU',
            width: const Some(40),
            height: const Some(30),
            quality: const Some(80),
          ),
        ),
        avatars.url(const BrowserImage(Browser.googleChrome)),
        avatars.url(
          const CreditCardImage(CreditCard.visa, width: Some(64)),
        ),
        avatars.url(
          const InitialsImage(
            'Anna Petrova',
            width: Some(64),
            height: Some(64),
            background: Some('ff8800'),
          ),
        ),
        avatars.url(
          const QrImage('a b&c', size: Some(300), margin: Some(2)),
        ),
        avatars.url(
          const QrImage('x', isDownload: true),
        ),
        avatars.url(FaviconImage(Uri.parse('https://flutter.dev'))),
        avatars.url(
          RemoteImage(
            Uri.parse('https://example.org/a.png?b=1'),
            width: const Some(100),
          ),
        ),
      ].map((url) => '$url');

      // Assert
      String at(String path, [String query = '']) =>
          'https://example.com/v1/avatars/$path?project=shop$query';
      expect(urls, [
        at('flags/ru'),
        at('flags/ru', '&width=40&height=30&quality=80'),
        at('browsers/ch'),
        at('credit-cards/visa', '&width=64'),
        at(
          'initials',
          '&name=Anna+Petrova&width=64&height=64&background=ff8800',
        ),
        at('qr', '&text=a+b%26c&size=300&margin=2'),
        at('qr', '&text=x&download=true'),
        at('favicon', '&url=https%3A%2F%2Fflutter.dev'),
        at('image', '&url=https%3A%2F%2Fexample.org%2Fa.png%3Fb%3D1&width=100'),
      ]);
    });

    test('gives a screenshot every setting, the permissions as a list', () {
      // Act
      final url = avatars.url(
        ScreenshotImage(
          Uri.parse('https://example.org'),
          viewportWidth: const Some(800),
          viewportHeight: const Some(600),
          scale: const Some(2),
          theme: const Some(BrowserTheme.dark),
          userAgent: const Some('bot'),
          isFullPage: true,
          locale: const Some('ru-RU'),
          latitude: const Some(55.75),
          longitude: const Some(37.62),
          accuracy: const Some(10),
          isTouch: true,
          permissions: const {
            BrowserPermission.geolocation,
            BrowserPermission.notifications,
          },
          sleep: const Some(1),
          width: const Some(400),
          height: const Some(300),
          quality: const Some(90),
          output: const Some(ImageFormat.webp),
        ),
      );

      // Assert
      expect(url.path, '/v1/avatars/screenshots');
      expect(url.queryParametersAll, {
        'project': ['shop'],
        'url': ['https://example.org'],
        'viewportWidth': ['800'],
        'viewportHeight': ['600'],
        'scale': ['2.0'],
        'theme': ['dark'],
        'userAgent': ['bot'],
        'fullpage': ['true'],
        'locale': ['ru-RU'],
        'latitude': ['55.75'],
        'longitude': ['37.62'],
        'accuracy': ['10.0'],
        'touch': ['true'],
        'permissions[]': ['geolocation', 'notifications'],
        'sleep': ['1'],
        'width': ['400'],
        'height': ['300'],
        'quality': ['90'],
        'output': ['webp'],
      });
    });

    test('keeps the path of an endpoint behind a proxy', () {
      // Arrange
      when(() => client.endPoint).thenReturn('https://example.com/api/v1/');

      // Act
      final url = avatars.url(const QrImage('x'));

      // Assert
      expect(url.path, '/api/v1/avatars/qr');
    });
  });

  group('get', () {
    test('reads each kind of image through its own address', () async {
      // Arrange
      final bytes = Uint8List.fromList([1, 2, 3]);
      answer(() => Response<dynamic>(data: bytes));
      final images = <(AvatarImage, String, Map<String, dynamic>)>[
        (
          flag('RU', width: const Some(40)),
          '/avatars/flags/ru',
          {'width': 40},
        ),
        (
          const BrowserImage(Browser.safari, quality: Some(50)),
          '/avatars/browsers/sf',
          {'quality': 50},
        ),
        (
          const CreditCardImage(CreditCard.mIR),
          '/avatars/credit-cards/mir',
          <String, dynamic>{},
        ),
        (
          const InitialsImage('Bo', background: Some('000000')),
          '/avatars/initials',
          {'name': 'Bo', 'background': '000000'},
        ),
        (
          const QrImage('hi', size: Some(10), isDownload: true),
          '/avatars/qr',
          {'text': 'hi', 'size': 10, 'download': true},
        ),
        (
          FaviconImage(Uri.parse('https://flutter.dev')),
          '/avatars/favicon',
          {'url': 'https://flutter.dev'},
        ),
        (
          RemoteImage(
            Uri.parse('https://example.org/a.png'),
            height: const Some(5),
          ),
          '/avatars/image',
          {'url': 'https://example.org/a.png', 'height': 5},
        ),
        (
          ScreenshotImage(
            Uri.parse('https://example.org'),
            isFullPage: true,
            permissions: const {BrowserPermission.camera},
          ),
          '/avatars/screenshots',
          {
            'url': 'https://example.org',
            'fullpage': true,
            'permissions': ['camera'],
          },
        ),
      ];

      for (final (image, path, params) in images) {
        // Act
        final result = await avatars.get(image).run();

        // Assert
        expect(result, Either<GetAvatarException, Uint8List>.right(bytes));
        final request = sent();
        expect(request.path, path);
        expect(request.params, params);
      }
    });

    for (final (error, matcher) in <(Object, Matcher)>[
      (
        AppwriteException('', 404, 'avatar_image_not_found'),
        isA<GetAvatarNotFound>(),
      ),
      (AppwriteException('', 429), isA<GetAvatarRateLimited>()),
      (
        AppwriteException('Hostname is not a known public domain.', 400),
        isA<GetAvatarRejected>().having(
          (rejected) => rejected.message,
          'message',
          const Some('Hostname is not a known public domain.'),
        ),
      ),
      (
        AppwriteException('', 503, 'general_server_error', '{}'),
        isA<GetAvatarServerError>().having(
          (failure) => failure.statusCode,
          'statusCode',
          503,
        ),
      ),
      (
        AppwriteException('SocketException: Connection refused'),
        isA<GetAvatarNoConnection>(),
      ),
      (StateError('bug'), isA<GetAvatarUnexpected>()),
    ]) {
      test('gives ${error.runtimeType} $error as what it is', () async {
        // Arrange
        answer(() => Error.throwWithStackTrace(error, StackTrace.current));

        // Act
        final result = await avatars.get(const QrImage('x')).run();

        // Assert
        expect(result.swap().toNullable(), matcher);
      });
    }

    test('repeats a read that failed for a passing reason', () async {
      // Arrange
      var calls = 0;
      avatars = AvatarsClient(
        avatars: Avatars(client),
        retry: const Some(RetryPolicy(firstPause: Duration.zero)),
      );
      answer(
        () => calls++ == 0
            ? throw AppwriteException('', 503, 'general_server_error', '{}')
            : Response<dynamic>(data: Uint8List(1)),
      );

      // Act
      final result = await avatars.get(const QrImage('x')).run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(calls, 2);
    });

    test('gives up waiting at the time limit', () async {
      // Arrange
      avatars = AvatarsClient(
        avatars: Avatars(client),
        timeout: const Some(Duration(milliseconds: 10)),
      );
      when(
        () => client.call(
          any(),
          path: any(named: 'path'),
          params: any(named: 'params'),
          headers: any(named: 'headers'),
          responseType: any(named: 'responseType'),
        ),
      ).thenAnswer((_) => Completer<Response<dynamic>>().future);

      // Act
      final result = await avatars.get(const QrImage('x')).run();

      // Assert
      expect(result.swap().toNullable(), isA<GetAvatarTimedOut>());
    });

    test('tells the observer the kind and the code, never the text', () async {
      // Arrange
      final observer = _Observer();
      avatars = AvatarsClient(
        avatars: Avatars(client),
        observer: Some(observer),
      );
      answer(() => Response<dynamic>(data: Uint8List(0)));

      // Act
      await avatars.get(flag('RU')).run();
      await avatars.get(const QrImage('secret')).run();

      // Assert
      expect(observer.calls, [
        'AvatarsClient.get(avatars flag, ru)',
        'AvatarsClient.get(avatars qr)',
      ]);
    });
  });
}
