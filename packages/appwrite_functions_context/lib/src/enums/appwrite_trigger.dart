/// {@template appwrite_trigger}
/// Describes how the Appwrite function execution was invoked: the
/// `x-appwrite-trigger` header.
/// {@endtemplate}
enum AppwriteTrigger {
  /// Function was triggered by an HTTP request
  http,

  /// Function was triggered by a scheduled execution
  schedule,

  /// Function was triggered by an Appwrite event
  event,

  /// Function was triggered by an email that arrived at one of its
  /// addresses (Appwrite Cloud): a POST to `/` with the email as a
  /// `multipart/form-data` body. See
  /// https://appwrite.io/docs/products/functions/email.
  email,

  /// Function was triggered in a way this package does not know: the
  /// header had a value other than the ones above. The raw value is in
  /// `AppwriteHeaders.triggerName`.
  unknown,
}

/// Extension on [AppwriteTrigger] to provide additional functionality.
extension AppwriteTriggerExtension on AppwriteTrigger {
  /// Returns the uppercase string value of the trigger.
  /// Example: AppwriteTrigger.http.value => 'HTTP'
  String get value => name.toUpperCase();

  /// Parses the value of the `x-appwrite-trigger` header, whatever its
  /// case.
  ///
  /// A missing or empty value is [AppwriteTrigger.http], as when the
  /// function runs outside Appwrite; any value this package does not know
  /// is [AppwriteTrigger.unknown], never [AppwriteTrigger.http].
  static AppwriteTrigger parse(String? value) {
    if (value == null || value.isEmpty) return AppwriteTrigger.http;

    switch (value.toLowerCase()) {
      case 'http':
        return AppwriteTrigger.http;
      case 'schedule':
        return AppwriteTrigger.schedule;
      case 'event':
        return AppwriteTrigger.event;
      case 'email':
        return AppwriteTrigger.email;
      default:
        return AppwriteTrigger.unknown;
    }
  }
}
