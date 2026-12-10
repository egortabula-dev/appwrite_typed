import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// What the server knows of countries, languages and currencies, and where
/// a request comes from.
///
/// Names come in the language of the client: one set with
/// `client.setLocale('ru')` gets them in Russian, sorted by them. A language
/// the server does not know gives English.
///
/// The lists do not change on the server, so each is read once for each
/// language and kept for the life of the client; callers at the same time
/// share one read. [detect] is asked every time.
///
/// The language is the one given to `setLocale`. One put in the header with
/// `addHeader` translates the names too, but the lists are kept as if they
/// were in the language of `setLocale`.
class LocaleClient {
  /// Creates a [LocaleClient].
  ///
  /// The time limit bounds each read, the retry policy repeats one that
  /// failed for a passing reason, and the observer hears about every read
  /// that goes to the server.
  ///
  /// The SDK's `Locale` has the name of Flutter's `Locale`: in a file that
  /// imports both, import one of them with a prefix.
  LocaleClient({
    required Locale locale,
    Option<ClientObserver> observer = const Option.none(),
    Option<Duration> timeout = const Some(defaultCallTimeout),
    Option<RetryPolicy> retry = const Option.none(),
  }) : _reader = LocaleReader(
         client: 'LocaleClient',
         location: () async => (await locale.get()).toMap(),
         list: (list) async => switch (list) {
           LocaleList.countries => (await locale.listCountries()).toMap(),
           LocaleList.euCountries => (await locale.listCountriesEU()).toMap(),
           LocaleList.phoneCodes =>
             (await locale.listCountriesPhones()).toMap(),
           LocaleList.continents => (await locale.listContinents()).toMap(),
           LocaleList.currencies => (await locale.listCurrencies()).toMap(),
           LocaleList.languages => (await locale.listLanguages()).toMap(),
           LocaleList.localeCodes => (await locale.listCodes()).toMap(),
         },
         language: () => locale.client.config['locale'] ?? '',
         classify: getLocaleExceptionOf,
         observer: observer,
         timeout: timeout,
         retry: retry,
       );

  final LocaleReader _reader;

  /// Where the request comes from, by the IP address the server sees.
  ///
  /// An address is not a place: a VPN or a mobile network may put the user
  /// in another country. Take it for a guess to start a form with, such as
  /// the phone code, not for a fact.
  TaskEither<GetLocaleException, IpLocation> detect() => _reader.detect();

  /// All the countries, sorted by name.
  TaskEither<GetLocaleException, List<LocaleCountry>> getCountries() =>
      _reader.getCountries();

  /// The countries of the European Union, sorted by name.
  TaskEither<GetLocaleException, List<LocaleCountry>> getEuCountries() =>
      _reader.getEuCountries();

  /// The telephone codes of the countries, sorted by code.
  TaskEither<GetLocaleException, List<PhoneCode>> getPhoneCodes() =>
      _reader.getPhoneCodes();

  /// The seven continents.
  TaskEither<GetLocaleException, List<LocaleContinent>> getContinents() =>
      _reader.getContinents();

  /// The currencies, in the order of the server: the most used first.
  TaskEither<GetLocaleException, List<LocaleCurrency>> getCurrencies() =>
      _reader.getCurrencies();

  /// The languages, sorted by code.
  TaskEither<GetLocaleException, List<LocaleLanguage>> getLanguages() =>
      _reader.getLanguages();

  /// The locales the server translates names into, sorted by code.
  TaskEither<GetLocaleException, List<LocaleCode>> getLocaleCodes() =>
      _reader.getLocaleCodes();
}

/// What an error thrown by reading the locale service means.
GetLocaleException getLocaleExceptionOf(Object error, StackTrace stackTrace) =>
    switch (error) {
      _ when isNoConnection(error) => const GetLocaleNoConnection(),
      AppwriteException(code: 401 || 403) => const GetLocaleForbidden(),
      AppwriteException(code: 429) => const GetLocaleRateLimited(),
      AppwriteException(serverErrorCode: final code?) => GetLocaleServerError(
        code,
      ),
      _ => GetLocaleUnexpected(error, stackTrace),
    };
