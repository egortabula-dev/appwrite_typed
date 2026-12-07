import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/call_retry.dart';
import 'package:appwrite_typed/src/call_timeout.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed/src/country_code.dart';
import 'package:appwrite_typed/src/failures.dart';
import 'package:appwrite_typed/src/observer.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';

/// A country, with its name in the language of the client.
@immutable
final class LocaleCountry {
  /// Creates a [LocaleCountry].
  const LocaleCountry({required this.code, required this.name});

  /// The code of the country.
  final CountryCode code;

  /// The name, such as `Germany`, or `Германия` for a client in Russian.
  final String name;

  @override
  bool operator ==(Object other) =>
      other is LocaleCountry && other.code == code && other.name == name;

  @override
  int get hashCode => Object.hash(code, name);

  @override
  String toString() => 'LocaleCountry(${code.value}, $name)';
}

/// The telephone code of a country, for a field of a phone number.
///
/// Countries may share a code: `+1` is the code of the United States and of
/// Canada, and each of them has an entry.
@immutable
final class PhoneCode {
  /// Creates a [PhoneCode].
  const PhoneCode({
    required this.code,
    required this.country,
    required this.countryName,
  });

  /// The code with its plus, such as `+7`.
  final String code;

  /// The country it is the code of.
  final CountryCode country;

  /// The name of the country in the language of the client.
  final String countryName;

  @override
  bool operator ==(Object other) =>
      other is PhoneCode &&
      other.code == code &&
      other.country == country &&
      other.countryName == countryName;

  @override
  int get hashCode => Object.hash(code, country, countryName);

  @override
  String toString() => 'PhoneCode($code, ${country.value})';
}

/// A continent.
@immutable
final class LocaleContinent {
  /// Creates a [LocaleContinent].
  const LocaleContinent({required this.code, required this.name});

  /// Two upper-case letters: `AF`, `AN`, `AS`, `EU`, `NA`, `OC` or `SA`.
  final String code;

  /// The name in the language of the client.
  final String name;

  @override
  bool operator ==(Object other) =>
      other is LocaleContinent && other.code == code && other.name == name;

  @override
  int get hashCode => Object.hash(code, name);

  @override
  String toString() => 'LocaleContinent($code, $name)';
}

/// A currency.
@immutable
final class LocaleCurrency {
  /// Creates a [LocaleCurrency].
  const LocaleCurrency({
    required this.code,
    required this.name,
    required this.namePlural,
    required this.symbol,
    required this.symbolNative,
    required this.decimalDigits,
    required this.rounding,
  });

  /// The code of ISO 4217, such as `EUR`.
  final String code;

  /// The name, such as `Euro`.
  final String name;

  /// The name of more than one, such as `euros`.
  final String namePlural;

  /// The symbol used abroad, such as `RUB`.
  final String symbol;

  /// The symbol used at home, such as `₽`.
  final String symbolNative;

  /// How many digits there are after the decimal point.
  final int decimalDigits;

  /// The step amounts are rounded to, 0 when they are not.
  final double rounding;

  @override
  bool operator ==(Object other) =>
      other is LocaleCurrency &&
      other.code == code &&
      other.name == name &&
      other.namePlural == namePlural &&
      other.symbol == symbol &&
      other.symbolNative == symbolNative &&
      other.decimalDigits == decimalDigits &&
      other.rounding == rounding;

  @override
  int get hashCode => Object.hash(
    code,
    name,
    namePlural,
    symbol,
    symbolNative,
    decimalDigits,
    rounding,
  );

  @override
  String toString() => 'LocaleCurrency($code, $name)';
}

/// A language.
@immutable
final class LocaleLanguage {
  /// Creates a [LocaleLanguage].
  const LocaleLanguage({
    required this.code,
    required this.name,
    required this.nativeName,
  });

  /// The code of ISO 639-1, two lower-case letters such as `de`.
  final String code;

  /// The name in English, such as `German`.
  final String name;

  /// The name in the language itself, such as `Deutsch`.
  final String nativeName;

  @override
  bool operator ==(Object other) =>
      other is LocaleLanguage &&
      other.code == code &&
      other.name == name &&
      other.nativeName == nativeName;

  @override
  int get hashCode => Object.hash(code, name, nativeName);

  @override
  String toString() => 'LocaleLanguage($code, $name)';
}

/// A locale the server can translate into: the value for `setLocale` of the
/// client.
@immutable
final class LocaleCode {
  /// Creates a [LocaleCode].
  const LocaleCode({required this.code, required this.name});

  /// The code, such as `ru` or `pt-br`.
  final String code;

  /// The name in English, such as `Portuguese (Brazil)`.
  final String name;

  @override
  bool operator ==(Object other) =>
      other is LocaleCode && other.code == code && other.name == name;

  @override
  int get hashCode => Object.hash(code, name);

  @override
  String toString() => 'LocaleCode($code, $name)';
}

/// Where the server thinks the request came from, by its IP address.
@immutable
final class IpLocation {
  /// Creates an [IpLocation].
  const IpLocation({
    required this.ip,
    required this.country,
    required this.continent,
    required this.isEu,
    required this.currency,
  });

  /// The address the request came from, as the server saw it.
  final String ip;

  /// The country, with its name in the language of the client. None for an
  /// address the server does not know: a private one, such as that of a
  /// computer in a local network.
  final Option<LocaleCountry> country;

  /// The continent, with its name in the language of the client.
  final Option<LocaleContinent> continent;

  /// Whether the country is a member of the European Union.
  final bool isEu;

  /// The code of the currency of the country, when the server knows it.
  final Option<String> currency;

  @override
  bool operator ==(Object other) =>
      other is IpLocation &&
      other.ip == ip &&
      other.country == country &&
      other.continent == continent &&
      other.isEu == isEu &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(ip, country, continent, isEu, currency);

  @override
  String toString() =>
      'IpLocation($ip, ${country.map((country) => country.code.value)})';
}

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
    required this._locale,
    this._observer = const Option.none(),
    this._timeout = const Some(defaultCallTimeout),
    this._retry = const Option.none(),
  });

  final Locale _locale;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final Option<RetryPolicy> _retry;
  final _lists = <String, Future<Either<GetLocaleException, List<Object>>>>{};

  /// Where the request comes from, by the IP address the server sees.
  ///
  /// An address is not a place: a VPN or a mobile network may put the user
  /// in another country. Take it for a guess to start a form with, such as
  /// the phone code, not for a fact.
  TaskEither<GetLocaleException, IpLocation> detect() => _read(
    'detect',
    'location',
    () async {
      final found = await _locale.get();
      return IpLocation(
        ip: found.ip,
        country: CountryCode.parse(found.countryCode).map(
          (code) => LocaleCountry(code: code, name: found.country),
        ),
        continent: Option.of(found.continentCode)
            .filter((code) => RegExp(r'^[A-Z]{2}$').hasMatch(code))
            .map((code) => LocaleContinent(code: code, name: found.continent)),
        isEu: found.eu,
        currency: Option.of(found.currency).filter(
          (currency) => currency.isNotEmpty,
        ),
      );
    },
  );

  /// All the countries, sorted by name.
  TaskEither<GetLocaleException, List<LocaleCountry>> getCountries() => _list(
    'getCountries',
    'countries',
    () async => [
      for (final country in (await _locale.listCountries()).countries)
        LocaleCountry(code: CountryCode.of(country.code), name: country.name),
    ],
  );

  /// The countries of the European Union, sorted by name.
  TaskEither<GetLocaleException, List<LocaleCountry>> getEuCountries() => _list(
    'getEuCountries',
    'euCountries',
    () async => [
      for (final country in (await _locale.listCountriesEU()).countries)
        LocaleCountry(code: CountryCode.of(country.code), name: country.name),
    ],
  );

  /// The telephone codes of the countries, sorted by code.
  TaskEither<GetLocaleException, List<PhoneCode>> getPhoneCodes() => _list(
    'getPhoneCodes',
    'phoneCodes',
    () async => [
      for (final phone in (await _locale.listCountriesPhones()).phones)
        PhoneCode(
          code: phone.code,
          country: CountryCode.of(phone.countryCode),
          countryName: phone.countryName,
        ),
    ],
  );

  /// The seven continents.
  TaskEither<GetLocaleException, List<LocaleContinent>> getContinents() =>
      _list(
        'getContinents',
        'continents',
        () async => [
          for (final continent in (await _locale.listContinents()).continents)
            LocaleContinent(code: continent.code, name: continent.name),
        ],
      );

  /// The currencies, in the order of the server: the most used first.
  TaskEither<GetLocaleException, List<LocaleCurrency>> getCurrencies() => _list(
    'getCurrencies',
    'currencies',
    () async => [
      for (final currency in (await _locale.listCurrencies()).currencies)
        LocaleCurrency(
          code: currency.code,
          name: currency.name,
          namePlural: currency.namePlural,
          symbol: currency.symbol,
          symbolNative: currency.symbolNative,
          decimalDigits: currency.decimalDigits,
          rounding: currency.rounding,
        ),
    ],
  );

  /// The languages, sorted by code.
  TaskEither<GetLocaleException, List<LocaleLanguage>> getLanguages() => _list(
    'getLanguages',
    'languages',
    () async => [
      for (final language in (await _locale.listLanguages()).languages)
        LocaleLanguage(
          code: language.code,
          name: language.name,
          nativeName: language.nativeName,
        ),
    ],
  );

  /// The locales the server translates names into, sorted by code.
  TaskEither<GetLocaleException, List<LocaleCode>> getLocaleCodes() => _list(
    'getLocaleCodes',
    'localeCodes',
    () async => [
      for (final code in (await _locale.listCodes()).localeCodes)
        LocaleCode(code: code.code, name: code.name),
    ],
  );

  TaskEither<GetLocaleException, List<T>> _list<T extends Object>(
    String method,
    String target,
    Future<List<T>> Function() read,
  ) => TaskEither(() async {
    final language = _language;
    final key = '$target $language';
    // Callers at the same time share one read.
    final reading = switch (_lists[key]) {
      final Future<Either<GetLocaleException, List<Object>>> kept => kept,
      _ => _lists[key] = _read(
        method,
        target,
        () async => List<T>.unmodifiable(await read()),
      ).run(),
    };
    final result = await reading;
    // A failure is not kept, and neither is a list read while the language
    // of the client changed: it may be in either language.
    if (result.isLeft() || _language != language) {
      if (identical(_lists[key], reading)) _lists.remove(key)?.ignore();
    }
    // The list was made as a list of [T]: the same list for every caller.
    return result.map((list) => list as List<T>);
  });

  String get _language => _locale.client.config['locale'] ?? '';

  TaskEither<GetLocaleException, T> _read<T>(
    String method,
    String target,
    Future<T> Function() read,
  ) {
    final call = ClientCall(
      client: 'LocaleClient',
      method: method,
      targetKind: CallTargetKind.locale,
      target: target,
    );
    return TaskEither.tryCatch(read, GetLocaleException.fromError)
        .retried(_retry, _observer, call, within: _timeout)
        .timedOut(_timeout, GetLocaleTimedOut.new)
        .observed(_observer, call);
  }
}

/// The ways reading from [LocaleClient] can fail.
sealed class GetLocaleException implements Exception {
  const GetLocaleException();

  /// Classifies an error thrown by the SDK call.
  static GetLocaleException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const GetLocaleNoConnection(),
        AppwriteException(code: 429) => const GetLocaleRateLimited(),
        AppwriteException(serverErrorCode: final code?) => GetLocaleServerError(
          code,
        ),
        _ => GetLocaleUnexpected(error, stackTrace),
      };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time.
final class GetLocaleNoConnection extends GetLocaleException
    implements NoConnectionFailure {
  /// Creates a [GetLocaleNoConnection].
  const GetLocaleNoConnection();

  @override
  String toString() => 'GetLocaleNoConnection()';
}

/// No answer came within the time limit of the client.
final class GetLocaleTimedOut extends GetLocaleException
    implements TimedOutFailure {
  /// Creates a [GetLocaleTimedOut].
  const GetLocaleTimedOut();

  @override
  String toString() => 'GetLocaleTimedOut()';
}

/// Too many requests: try again later.
final class GetLocaleRateLimited extends GetLocaleException
    implements RateLimitedFailure {
  /// Creates a [GetLocaleRateLimited].
  const GetLocaleRateLimited();

  @override
  String toString() => 'GetLocaleRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501.
final class GetLocaleServerError extends GetLocaleException
    implements ServerErrorFailure {
  /// Creates a [GetLocaleServerError].
  const GetLocaleServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetLocaleServerError(statusCode: $statusCode)';
}

/// Anything else, an answer that could not be read among it.
final class GetLocaleUnexpected extends GetLocaleException
    implements UnexpectedFailure {
  /// Creates a [GetLocaleUnexpected].
  const GetLocaleUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetLocaleUnexpected($error)';
}
