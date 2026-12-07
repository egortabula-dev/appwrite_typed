import 'dart:async';

import 'package:appwrite/appwrite.dart';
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
  late Map<String, String> config;
  late LocaleClient locale;

  setUpAll(() => registerFallbackValue(HttpMethod.get));

  setUp(() {
    client = _MockClient();
    config = {'project': 'shop'};
    when(() => client.config).thenReturn(config);
    locale = LocaleClient(locale: Locale(client));
  });

  void answer(String path, Object Function() respond) => when(
    () => client.call(
      HttpMethod.get,
      path: path,
      params: any(named: 'params'),
      headers: any(named: 'headers'),
      responseType: any(named: 'responseType'),
    ),
  ).thenAnswer((_) async => Response<dynamic>(data: respond()));

  int asked(String path) => verify(
    () => client.call(
      HttpMethod.get,
      path: path,
      params: any(named: 'params'),
      headers: any(named: 'headers'),
      responseType: any(named: 'responseType'),
    ),
  ).callCount;

  Map<String, dynamic> countries(List<(String, String)> rows) => {
    'total': rows.length,
    'countries': [
      for (final (code, name) in rows) {'code': code, 'name': name},
    ],
  };

  group('lists', () {
    test('reads every list into its own values', () async {
      // Arrange
      answer('/locale/countries', () => countries([('DE', 'Germany')]));
      answer('/locale/countries/eu', () => countries([('AT', 'Austria')]));
      answer(
        '/locale/countries/phones',
        () => {
          'total': 2,
          'phones': [
            {'code': '+1', 'countryCode': 'CA', 'countryName': 'Canada'},
            {'code': '+1', 'countryCode': 'US', 'countryName': 'United States'},
          ],
        },
      );
      answer(
        '/locale/continents',
        () => {
          'total': 1,
          'continents': [
            {'code': 'EU', 'name': 'Europe'},
          ],
        },
      );
      answer(
        '/locale/currencies',
        () => {
          'total': 1,
          'currencies': [
            {
              'symbol': 'RUB',
              'name': 'Russian Ruble',
              'symbolNative': '₽.',
              'decimalDigits': 2,
              'rounding': 0,
              'code': 'RUB',
              'namePlural': 'Russian rubles',
            },
          ],
        },
      );
      answer(
        '/locale/languages',
        () => {
          'total': 1,
          'languages': [
            {'code': 'de', 'name': 'German', 'nativeName': 'Deutsch'},
          ],
        },
      );
      answer(
        '/locale/codes',
        () => {
          'total': 1,
          'localeCodes': [
            {'code': 'pt-br', 'name': 'Portuguese (Brazil)'},
          ],
        },
      );

      // Act
      final results = [
        await locale.getCountries().run(),
        await locale.getEuCountries().run(),
        await locale.getPhoneCodes().run(),
        await locale.getContinents().run(),
        await locale.getCurrencies().run(),
        await locale.getLanguages().run(),
        await locale.getLocaleCodes().run(),
      ];

      // Assert
      expect(results.map((result) => result.getOrElse((l) => fail('$l'))), [
        [const LocaleCountry(code: CountryCode('DE'), name: 'Germany')],
        [const LocaleCountry(code: CountryCode('AT'), name: 'Austria')],
        [
          const PhoneCode(
            code: '+1',
            country: CountryCode('CA'),
            countryName: 'Canada',
          ),
          const PhoneCode(
            code: '+1',
            country: CountryCode('US'),
            countryName: 'United States',
          ),
        ],
        [const LocaleContinent(code: 'EU', name: 'Europe')],
        [
          const LocaleCurrency(
            code: 'RUB',
            name: 'Russian Ruble',
            namePlural: 'Russian rubles',
            symbol: 'RUB',
            symbolNative: '₽.',
            decimalDigits: 2,
            rounding: 0,
          ),
        ],
        [
          const LocaleLanguage(
            code: 'de',
            name: 'German',
            nativeName: 'Deutsch',
          ),
        ],
        [const LocaleCode(code: 'pt-br', name: 'Portuguese (Brazil)')],
      ]);
    });

    test('reads a list once for each language, and tells the observer of '
        'the reads only', () async {
      // Arrange
      final observer = _Observer();
      locale = LocaleClient(locale: Locale(client), observer: Some(observer));
      answer(
        '/locale/countries',
        () => config['locale'] == 'ru'
            ? countries([('DE', 'Германия')])
            : countries([('DE', 'Germany')]),
      );

      // Act
      final first = await locale.getCountries().run();
      final again = await locale.getCountries().run();
      config['locale'] = 'ru';
      final russian = await locale.getCountries().run();
      final russianAgain = await locale.getCountries().run();

      // Assert
      expect(again, first);
      expect(
        russian.map((list) => list.single.name),
        Either<GetLocaleException, String>.right('Германия'),
      );
      expect(russianAgain, russian);
      expect(asked('/locale/countries'), 2);
      expect(observer.calls, [
        'LocaleClient.getCountries(locale countries)',
        'LocaleClient.getCountries(locale countries)',
      ]);
    });

    test('gives callers at the same time one read', () async {
      // Arrange
      final answered = Completer<void>();
      when(
        () => client.call(
          HttpMethod.get,
          path: '/locale/countries',
          params: any(named: 'params'),
          headers: any(named: 'headers'),
          responseType: any(named: 'responseType'),
        ),
      ).thenAnswer((_) async {
        await answered.future;
        return Response<dynamic>(data: countries([('DE', 'Germany')]));
      });

      // Act
      final first = locale.getCountries().run();
      final second = locale.getCountries().run();
      answered.complete();
      final results = await Future.wait([first, second]);

      // Assert
      expect(results.first, results.last);
      expect(asked('/locale/countries'), 1);
    });

    test('does not keep a list read while the language changed', () async {
      // Arrange
      final answered = Completer<void>();
      var calls = 0;
      when(
        () => client.call(
          HttpMethod.get,
          path: '/locale/countries',
          params: any(named: 'params'),
          headers: any(named: 'headers'),
          responseType: any(named: 'responseType'),
        ),
      ).thenAnswer((_) async {
        if (calls++ == 0) await answered.future;
        return Response<dynamic>(data: countries([('DE', 'Germany')]));
      });

      // Act
      final reading = locale.getCountries().run();
      config['locale'] = 'ru';
      answered.complete();
      await reading;
      config.remove('locale');
      await locale.getCountries().run();

      // Assert
      expect(asked('/locale/countries'), 2);
    });

    test('repeats a read that failed for a passing reason', () async {
      // Arrange
      var calls = 0;
      locale = LocaleClient(
        locale: Locale(client),
        retry: const Some(RetryPolicy(firstPause: Duration.zero)),
      );
      answer(
        '/locale/continents',
        () => calls++ == 0
            ? throw AppwriteException('', 503, 'general_server_error', '{}')
            : {'total': 0, 'continents': <Object>[]},
      );

      // Act
      final result = await locale.getContinents().run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(calls, 2);
    });

    test('gives up waiting at the time limit', () async {
      // Arrange
      locale = LocaleClient(
        locale: Locale(client),
        timeout: const Some(Duration(milliseconds: 10)),
      );
      when(
        () => client.call(
          HttpMethod.get,
          path: '/locale',
          params: any(named: 'params'),
          headers: any(named: 'headers'),
          responseType: any(named: 'responseType'),
        ),
      ).thenAnswer((_) => Completer<Response<dynamic>>().future);

      // Act
      final result = await locale.detect().run();

      // Assert
      expect(result.swap().toNullable(), isA<GetLocaleTimedOut>());
    });

    test('keeps no failure: the next call asks again', () async {
      // Arrange
      var calls = 0;
      answer(
        '/locale/countries',
        () => calls++ == 0
            ? throw AppwriteException('SocketException: Connection refused')
            : countries([('DE', 'Germany')]),
      );

      // Act
      final failed = await locale.getCountries().run();
      final next = await locale.getCountries().run();

      // Assert
      expect(failed.swap().toNullable(), isA<GetLocaleNoConnection>());
      expect(
        next.map((list) => list.length),
        Either<GetLocaleException, int>.right(1),
      );
    });

    test('gives a list that cannot be changed', () async {
      // Arrange
      answer('/locale/countries', () => countries([('DE', 'Germany')]));

      // Act
      final list = (await locale.getCountries().run()).getOrElse(
        (l) => fail('$l'),
      );

      // Assert
      expect(list.clear, throwsUnsupportedError);
    });
  });

  group('detect', () {
    test('gives where the request comes from', () async {
      // Arrange
      answer(
        '/locale',
        () => {
          'ip': '1.2.3.4',
          'countryCode': 'DE',
          'country': 'Germany',
          'continentCode': 'EU',
          'continent': 'Europe',
          'eu': true,
          'currency': 'EUR',
        },
      );

      // Act
      final result = await locale.detect().run();

      // Assert
      final found = result.getOrElse((l) => fail('$l'));
      expect(found.ip, '1.2.3.4');
      expect(
        found,
        const IpLocation(
          ip: '1.2.3.4',
          country: Some(
            LocaleCountry(code: CountryCode('DE'), name: 'Germany'),
          ),
          continent: Some(LocaleContinent(code: 'EU', name: 'Europe')),
          isEu: true,
          currency: Some('EUR'),
        ),
      );
    });

    test('gives none of what the server does not know, and asks every '
        'time', () async {
      // Arrange
      answer(
        '/locale',
        () => {
          'ip': '10.0.0.1',
          'countryCode': '--',
          'country': 'Unknown',
          'continentCode': '--',
          'continent': 'Unknown',
          'eu': false,
          'currency': '',
        },
      );

      // Act
      await locale.detect().run();
      final result = await locale.detect().run();

      // Assert
      final found = result.getOrElse((l) => fail('$l'));
      // Not a country called Unknown: no country.
      expect(found.country, const Option<LocaleCountry>.none());
      expect(found.continent, const Option<LocaleContinent>.none());
      expect(found.currency, const Option<String>.none());
      expect(asked('/locale'), 2);
    });
  });

  for (final (error, matcher) in <(Object, Matcher)>[
    (AppwriteException('', 429), isA<GetLocaleRateLimited>()),
    (
      AppwriteException('', 503, 'general_server_error', '{}'),
      isA<GetLocaleServerError>(),
    ),
    (
      AppwriteException('SocketException: Connection refused'),
      isA<GetLocaleNoConnection>(),
    ),
    (StateError('bug'), isA<GetLocaleUnexpected>()),
  ]) {
    test('gives $error as what it is', () async {
      // Arrange
      answer(
        '/locale/continents',
        () => Error.throwWithStackTrace(error, StackTrace.current),
      );

      // Act
      final result = await locale.getContinents().run();

      // Assert
      expect(result.swap().toNullable(), matcher);
    });
  }

  group('CountryCode.parse', () {
    test('takes two letters in any case, and nothing else', () {
      // Act
      final parsed = ['ru', 'RU', 'Ru', '--', '', 'RUS', 'r1'].map(
        CountryCode.parse,
      );

      // Assert
      expect(parsed, [
        const Some(CountryCode('RU')),
        const Some(CountryCode('RU')),
        const Some(CountryCode('RU')),
        const Option<CountryCode>.none(),
        const Option<CountryCode>.none(),
        const Option<CountryCode>.none(),
        const Option<CountryCode>.none(),
      ]);
    });
  });
}
