/// Where the repository keeps the last signed-in user between the runs of
/// the app. The app implements it over the storage it already uses.
abstract interface class UserCache {
  /// The saved user, or `null` when there is none.
  Future<String?> read();

  Future<void> write(String user);

  Future<void> clear();
}
