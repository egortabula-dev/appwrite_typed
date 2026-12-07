import 'package:fpdart/fpdart.dart';

/// The code of a country: two upper-case letters of ISO 3166-1, such as `RU`
/// or `DE`.
///
/// The server gives countries by this code in the lists of `LocaleClient`,
/// in the location it detects and in the sessions of an account. It is what
/// `FlagImage.of` takes.
///
/// The constructor takes the code as it is: write it in upper case, or two
/// codes of one country are not equal. [CountryCode.of] and [parse] make it
/// upper case.
extension type const CountryCode(String value) implements Object {
  /// The code [code] in upper case, as the server writes it: `ru` is `RU`.
  factory CountryCode.of(String code) => CountryCode(code.toUpperCase());

  /// The code in [text], when it is two letters, in any case. The server
  /// writes `--` or nothing for an address it does not know: that is none.
  static Option<CountryCode> parse(String text) =>
      RegExp(r'^[A-Za-z]{2}$').hasMatch(text)
      ? Some(CountryCode.of(text))
      : const Option.none();
}
