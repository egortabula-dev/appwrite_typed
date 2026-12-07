// Checks the images of Avatars and the lists of Locale against a real
// Appwrite server, as a guest.
//
// Skipped unless APPWRITE_API_KEY is set, like the other live tests; nothing
// here needs the key, and nothing is written.

import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:auth_client/auth_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

const _endpoint = 'https://appwrite.egortabula.dev/v1';

Client _client() => Client().setEndpoint(_endpoint).setProject('testproject');

T _right<L, T>(Either<L, T> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

Future<(int, String, List<int>)> _open(Uri url) async {
  final client = HttpClient();
  try {
    final response = await (await client.getUrl(url)).close();
    final bytes = await response.fold<List<int>>(
      [],
      (all, chunk) => all..addAll(chunk),
    );
    return (
      response.statusCode,
      response.headers.contentType?.mimeType ?? '',
      bytes,
    );
  } finally {
    client.close();
  }
}

/// The width and the height of a PNG, from its header.
(int, int) _pngSize(List<int> bytes) {
  int at(int offset) =>
      bytes[offset] << 24 |
      bytes[offset + 1] << 16 |
      bytes[offset + 2] << 8 |
      bytes[offset + 3];
  expect(bytes.take(4), [0x89, 0x50, 0x4E, 0x47], reason: 'not a PNG');
  return (at(16), at(20));
}

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  final skip = apiKey == null ? 'APPWRITE_API_KEY is not set' : null;

  setUpAll(_useRealServer);

  group('Avatars', skip: skip, () {
    late AvatarsClient avatars;

    setUp(() => avatars = AvatarsClient(avatars: Avatars(_client())));

    FlagImage flag(String code) =>
        FlagImage.of(CountryCode(code)).getOrElse(() => fail('no flag'));

    test('every kind of image opens by its link without a session, and '
        'reads the same through the client', () async {
      final images = <AvatarImage>[
        flag('RU'),
        const BrowserImage(Browser.googleChrome),
        const CreditCardImage(CreditCard.mIR),
        const InitialsImage('Anna Petrova', background: Some('ff8800')),
        const QrImage('https://example.com/a b', margin: Some(1)),
        FaviconImage(Uri.parse('https://flutter.dev')),
        RemoteImage(
          Uri.parse(
            'https://www.google.com/images/branding/googlelogo/2x/'
            'googlelogo_color_272x92dp.png',
          ),
          width: const Some(100),
        ),
      ];

      for (final image in images) {
        final (status, type, bytes) = await _open(avatars.url(image));
        final read = _right(await avatars.get(image).run());

        expect(status, 200, reason: '$image');
        expect(type, startsWith('image/'), reason: '$image');
        expect(read.take(4), bytes.take(4), reason: '$image');
      }
    });

    test(
      'a screenshot is taken with its settings',
      () async {
        final image = ScreenshotImage(
          Uri.parse('https://example.com'),
          viewportWidth: const Some(800),
          viewportHeight: const Some(600),
          theme: const Some(BrowserTheme.dark),
          isFullPage: true,
          permissions: const {BrowserPermission.geolocation},
          width: const Some(400),
          output: const Some(ImageFormat.webp),
        );

        final (status, type, _) = await _open(avatars.url(image));
        final read = _right(await avatars.get(image).run());

        expect(status, 200);
        expect(type, 'image/webp');
        expect(String.fromCharCodes(read.sublist(8, 12)), 'WEBP');
      },
      timeout: const Timeout(Duration(minutes: 1)),
    );

    test('come in the sizes the README gives', () async {
      final flagBytes = _right(await avatars.get(flag('DE')).run());
      final initials = _right(
        await avatars.get(const InitialsImage('Bo')).run(),
      );
      final qr = _right(await avatars.get(const QrImage('x')).run());
      final sized = _right(
        await avatars
            .get(
              FlagImage.of(
                const CountryCode('DE'),
                width: const Some(40),
                height: const Some(0),
              ).getOrElse(() => fail('no flag')),
            )
            .run(),
      );

      expect(_pngSize(flagBytes), (100, 100));
      expect(_pngSize(initials), (500, 500));
      expect(_pngSize(qr), (400, 400));
      expect(_pngSize(sized), (40, 30));
    });

    test('a size out of range, a private address and a missing image are '
        'what they are', () async {
      final tooWide = await avatars
          .get(
            FlagImage.of(
              const CountryCode('DE'),
              width: const Some(maximumAvatarSize + 1),
            ).getOrElse(() => fail('no flag')),
          )
          .run();
      final tooLargeQr = await avatars
          .get(const QrImage('x', size: Some(QrImage.maximumSize + 1)))
          .run();
      final private = await avatars
          .get(FaviconImage(Uri.parse('http://localhost')))
          .run();
      final missing = await avatars
          .get(RemoteImage(Uri.parse('https://example.com')))
          .run();

      expect(tooWide.getLeft().toNullable(), isA<GetAvatarRejected>());
      expect(tooLargeQr.getLeft().toNullable(), isA<GetAvatarRejected>());
      expect(private.getLeft().toNullable(), isA<GetAvatarRejected>());
      expect(missing.getLeft().toNullable(), isA<GetAvatarNotFound>());
    });

    test('every country of Locale with a flag has one on the server, and '
        'the three without are the ones the README names', () async {
      final countries = _right(
        await LocaleClient(locale: Locale(_client())).getCountries().run(),
      );

      final without = [
        for (final country in countries)
          if (FlagImage.of(country.code).isNone()) country.code.value,
      ];
      final flags = [
        for (final country in countries)
          if (FlagImage.of(country.code) case Some(:final value)) value,
      ];
      final broken = <String>[];
      for (var at = 0; at < flags.length; at += 20) {
        await Future.wait([
          for (final image in flags.skip(at).take(20))
            _open(avatars.url(image)).then((opened) {
              if (opened.$1 != 200) broken.add(image.flag.value);
            }),
        ]);
      }

      expect(without, unorderedEquals(['HK', 'PS', 'TW']));
      expect(broken, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 2)));
  });

  group('Locale', skip: skip, () {
    test('detects where the request comes from', () async {
      final found = _right(
        await LocaleClient(locale: Locale(_client())).detect().run(),
      );

      expect(found.ip, isNotEmpty);
      expect(
        found.country.map((country) => country.code.value.length),
        const Some(2),
      );
      expect(
        found.continent.map((continent) => continent.code.length),
        const Some(2),
      );
    });

    test('gives every list', () async {
      final locale = LocaleClient(locale: Locale(_client()));

      final countries = _right(await locale.getCountries().run());
      final eu = _right(await locale.getEuCountries().run());
      final phones = _right(await locale.getPhoneCodes().run());
      final continents = _right(await locale.getContinents().run());
      final currencies = _right(await locale.getCurrencies().run());
      final languages = _right(await locale.getLanguages().run());
      final codes = _right(await locale.getLocaleCodes().run());

      expect(countries.length, greaterThan(190));
      expect(
        countries,
        contains(const LocaleCountry(code: CountryCode('DE'), name: 'Germany')),
      );
      expect(eu.length, 27);
      expect(
        phones.where((phone) => phone.code == '+1').map((p) => p.country),
        containsAll([const CountryCode('US'), const CountryCode('CA')]),
      );
      expect(continents.map((continent) => continent.code), [
        'AF',
        'AN',
        'AS',
        'EU',
        'NA',
        'OC',
        'SA',
      ]);
      expect(
        currencies
            .where((currency) => currency.code == 'RUB')
            .single
            .decimalDigits,
        2,
      );
      expect(
        languages.where((language) => language.code == 'de').single.nativeName,
        'Deutsch',
      );
      expect(codes.map((code) => code.code), contains('ru'));
    });

    test('gives names in the language of the client, sorted by it', () async {
      final russian = LocaleClient(
        locale: Locale(_client()..setLocale('ru')),
      );
      final unknown = LocaleClient(
        locale: Locale(_client()..setLocale('zz')),
      );

      final countries = _right(await russian.getCountries().run());
      final english = _right(await unknown.getCountries().run());

      expect(
        countries.where((country) => country.code.value == 'DE').single.name,
        'Германия',
      );
      final names = countries.map((country) => country.name).toList();
      expect(names.first, startsWith('А'));
      expect(
        english.where((country) => country.code.value == 'DE').single.name,
        'Germany',
      );
    });
  });
}
