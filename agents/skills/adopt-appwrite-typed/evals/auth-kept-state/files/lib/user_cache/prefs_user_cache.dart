import 'package:auth_repository/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the last signed-in user in `shared_preferences`, so that the next
/// start shows them before the server answers.
class PrefsUserCache implements UserCache {
  const PrefsUserCache(this._preferences);

  static const _key = 'cabinet.last_user';

  final SharedPreferences _preferences;

  @override
  Future<String?> read() async => _preferences.getString(_key);

  @override
  Future<void> write(String user) => _preferences.setString(_key, user);

  @override
  Future<void> clear() => _preferences.remove(_key);
}
