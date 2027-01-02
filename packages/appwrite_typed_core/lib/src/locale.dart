import 'dart:async';

import 'package:appwrite_typed_core/src/call_retry.dart';
import 'package:appwrite_typed_core/src/call_timeout.dart';
import 'package:appwrite_typed_core/src/failures.dart';
import 'package:appwrite_typed_core/src/observer.dart';
import 'package:appwrite_typed_core/src/session.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';

/// A country, with its name in the language asked for.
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

/// A list the locale service of the server gives.
enum LocaleList {
  /// All the countries.
  countries,

  /// The countries of the European Union.
  euCountries,

  /// The telephone codes of the countries.
  phoneCodes,

  /// The continents.
  continents,

  /// The currencies.
  currencies,

  /// The languages.
  languages,

  /// The locales the server translates names into.
  localeCodes,
}

/// Reads the locale service of the server for `LocaleClient` of
/// `appwrite_typed` and of `appwrite_typed_server`, which give it their SDK.
///
/// The lists do not change on the server, so each is read once for each
/// language and kept for the life of the reader; callers at the same time
/// share one read. [detect] is asked every time.
final class LocaleReader {
  /// Creates a [LocaleReader].
  ///
  /// [location] reads where the request comes from and [list] a list, both
  /// as the SDK's `toMap` gives them. [language] is the language the SDK
  /// asks in now, and [classify] tells what an error of the SDK means.
  LocaleReader({
    required this.client,
    required Future<Map<String, dynamic>> Function() location,
    required Future<Map<String, dynamic>> Function(LocaleList list) list,
    required String Function() language,
    required GetLocaleException Function(Object error, StackTrace stackTrace)
    classify,
    this.observer = const Option.none(),
    this.timeout = const Some(defaultCallTimeout),
    this.retry = const Option.none(),
  }) : _location = location,
       _readList = list,
       _language = language,
       _classify = classify;

  /// The name of the client the observer is told about.
  final String client;

  /// Hears about every read that goes to the server.
  final Option<ClientObserver> observer;

  /// Bounds each read.
  final Option<Duration> timeout;

  /// Repeats a read that failed for a passing reason.
  final Option<RetryPolicy> retry;

  final Future<Map<String, dynamic>> Function() _location;
  final Future<Map<String, dynamic>> Function(LocaleList list) _readList;
  final String Function() _language;
  final GetLocaleException Function(Object error, StackTrace stackTrace)
  _classify;
  final _lists = <String, Future<Either<GetLocaleException, List<Object>>>>{};

  /// Where the request comes from, by the IP address the server sees.
  TaskEither<GetLocaleException, IpLocation> detect() =>
      _read('detect', 'location', () async {
        final found = await _location();
        final countryName = '${found['country'] ?? ''}';
        final continentName = '${found['continent'] ?? ''}';
        final currency = '${found['currency'] ?? ''}';
        return IpLocation(
          ip: '${found['ip'] ?? ''}',
          country: CountryCode.parse(
            '${found['countryCode'] ?? ''}',
          ).map((code) => LocaleCountry(code: code, name: countryName)),
          continent: Option.of('${found['continentCode'] ?? ''}')
              .filter((code) => RegExp(r'^[A-Z]{2}$').hasMatch(code))
              .map((code) => LocaleContinent(code: code, name: continentName)),
          isEu: found['eu'] == true,
          currency: Option.of(currency).filter((value) => value.isNotEmpty),
        );
      });

  /// All the countries, sorted by name.
  TaskEither<GetLocaleException, List<LocaleCountry>> getCountries() =>
      _list('getCountries', LocaleList.countries, 'countries', _country);

  /// The countries of the European Union, sorted by name.
  TaskEither<GetLocaleException, List<LocaleCountry>> getEuCountries() =>
      _list('getEuCountries', LocaleList.euCountries, 'countries', _country);

  /// The telephone codes of the countries, sorted by code.
  TaskEither<GetLocaleException, List<PhoneCode>> getPhoneCodes() => _list(
    'getPhoneCodes',
    LocaleList.phoneCodes,
    'phones',
    (map) => PhoneCode(
      code: '${map['code']}',
      country: CountryCode.of('${map['countryCode']}'),
      countryName: '${map['countryName']}',
    ),
  );

  /// The seven continents.
  TaskEither<GetLocaleException, List<LocaleContinent>> getContinents() =>
      _list(
        'getContinents',
        LocaleList.continents,
        'continents',
        (map) =>
            LocaleContinent(code: '${map['code']}', name: '${map['name']}'),
      );

  /// The currencies, in the order of the server: the most used first.
  TaskEither<GetLocaleException, List<LocaleCurrency>> getCurrencies() => _list(
    'getCurrencies',
    LocaleList.currencies,
    'currencies',
    (map) => LocaleCurrency(
      code: '${map['code']}',
      name: '${map['name']}',
      namePlural: '${map['namePlural']}',
      symbol: '${map['symbol']}',
      symbolNative: '${map['symbolNative']}',
      decimalDigits: (map['decimalDigits'] as num).toInt(),
      rounding: (map['rounding'] as num).toDouble(),
    ),
  );

  /// The languages, sorted by code.
  TaskEither<GetLocaleException, List<LocaleLanguage>> getLanguages() => _list(
    'getLanguages',
    LocaleList.languages,
    'languages',
    (map) => LocaleLanguage(
      code: '${map['code']}',
      name: '${map['name']}',
      nativeName: '${map['nativeName']}',
    ),
  );

  /// The locales the server translates names into, sorted by code.
  TaskEither<GetLocaleException, List<LocaleCode>> getLocaleCodes() => _list(
    'getLocaleCodes',
    LocaleList.localeCodes,
    'localeCodes',
    (map) => LocaleCode(code: '${map['code']}', name: '${map['name']}'),
  );

  static LocaleCountry _country(Map<String, dynamic> map) => LocaleCountry(
    code: CountryCode.of('${map['code']}'),
    name: '${map['name']}',
  );

  TaskEither<GetLocaleException, List<T>> _list<T extends Object>(
    String method,
    LocaleList list,
    String key,
    T Function(Map<String, dynamic> map) item,
  ) => TaskEither(() async {
    final language = _language();
    final kept = '${list.name} $language';
    // Callers at the same time share one read.
    final reading = switch (_lists[kept]) {
      final Future<Either<GetLocaleException, List<Object>>> reading => reading,
      _ => _lists[kept] = _read(
        method,
        list.name,
        () async => List<T>.unmodifiable([
          for (final map in (await _readList(list))[key] as List)
            item(Map<String, dynamic>.from(map as Map)),
        ]),
      ).run(),
    };
    final result = await reading;
    // A failure is not kept, and neither is a list read while the language
    // changed: it may be in either language.
    if (result.isLeft() || _language() != language) {
      if (identical(_lists[kept], reading)) _lists.remove(kept)?.ignore();
    }
    // The list was made as a list of [T]: the same list for every caller.
    return result.map((list) => list as List<T>);
  });

  TaskEither<GetLocaleException, T> _read<T>(
    String method,
    String target,
    Future<T> Function() read,
  ) {
    final call = ClientCall(
      client: client,
      method: method,
      targetKind: CallTargetKind.locale,
      target: target,
    );
    return TaskEither.tryCatch(read, _classify)
        .retried(retry, observer, call, within: timeout)
        .timedOut(timeout, GetLocaleTimedOut.new)
        .observed(observer, call);
  }
}

/// The ways reading the locale service can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetLocaleException implements ClientFailure {
  const GetLocaleException();

  @override
  FailureKind get kind => switch (this) {
    GetLocaleNoConnection() => FailureKind.noConnection,
    GetLocaleTimedOut() => FailureKind.timedOut,
    GetLocaleForbidden() => FailureKind.forbidden,
    GetLocaleRateLimited() => FailureKind.rateLimited,
    GetLocaleServerError() => FailureKind.serverError,
    GetLocaleUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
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

/// The caller may not read it: an API key without the `locale.read` scope.
final class GetLocaleForbidden extends GetLocaleException
    implements ForbiddenFailure {
  /// Creates a [GetLocaleForbidden].
  const GetLocaleForbidden();

  @override
  String toString() => 'GetLocaleForbidden()';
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
