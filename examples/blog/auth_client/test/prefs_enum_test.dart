// Checks that the preferences of an account keep a value of an enum this
// build does not know. Needs no server.

import 'package:auth_client/auth_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  test('a theme set by a newer build does not break the preferences', () {
    final prefs = AuthPrefs.fromMap(const {'theme': 'sepia', 'locale': 'ru'});

    expect(prefs.theme, const UnknownValue<AuthTheme>('sepia'));
    expect(prefs.locale, const Option.of('ru'));
  });

  test('changing another preference sends the unknown theme back as it '
      'was', () {
    final prefs = AuthPrefs.fromMap(const {'theme': 'sepia'});

    expect(prefs.copyWith(onboarded: true).toMap(), {
      'theme': 'sepia',
      'onboarded': true,
    });
  });

  test('a theme is set with its constant', () {
    const prefs = AuthPrefs(theme: KnownValue(AuthTheme.dark));

    expect(prefs.toMap()['theme'], 'dark');
    expect(const AuthPrefs().theme, const KnownValue(AuthTheme.light));
  });

  test('a theme set by a newer build is reported without its value', () {
    final prefs = AuthPrefs.fromMap(const {'theme': 'sepia'});

    expect(prefs.unknownValues, const [
      UnknownEnumValue(
        source: 'account.prefs.theme',
        raw: 'sepia',
        origin: EnumOrigin.preference,
      ),
    ]);
    expect(
      prefs.unknownValues.single.toString(),
      'account.prefs.theme (value not shown)',
    );
    expect(const AuthPrefs().unknownValues, isEmpty);
  });
}
