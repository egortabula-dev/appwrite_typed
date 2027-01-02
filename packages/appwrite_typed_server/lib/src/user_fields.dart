import 'package:appwrite_typed_core/appwrite_typed_core.dart';

/// Stands for a user of the project in the types of filters and sort orders,
/// so that a filter of users cannot go to the client of a table. It is never
/// created.
abstract final class ProjectUserRow {}

/// What a page of users can be filtered and sorted by.
///
/// They are named as the fields of the user a read gives:
///
/// ```dart
/// users.getUsers(
///   where: [ProjectUserFields.email.equal('ann@example.com')],
/// );
/// ```
///
/// A filter compares the whole value; to look for a part of the name, the
/// email, the phone number or the id, use `search`.
abstract final class ProjectUserFields {
  /// The id of the user, as text: `userId.value`.
  static const id = Column<ProjectUserRow, String>(r'$id');

  /// The name.
  static const name = StringColumn<ProjectUserRow>('name');

  /// The email. The server keeps it in lower case, so the value to compare
  /// with has to be in lower case too.
  static const email = StringColumn<ProjectUserRow>('email');

  /// The phone number in the international format: `+` and the digits.
  static const phone = StringColumn<ProjectUserRow>('phone');

  /// Whether the user may sign in: false for a blocked one.
  static const isActive = BoolColumn<ProjectUserRow>('status');

  /// Whether the email is verified.
  static const isEmailVerified = BoolColumn<ProjectUserRow>(
    'emailVerification',
  );

  /// Whether the phone number is verified.
  static const isPhoneVerified = BoolColumn<ProjectUserRow>(
    'phoneVerification',
  );

  /// The labels, as text: `label.value`.
  static const labels = ListColumn<ProjectUserRow, String>('labels');

  /// When the user registered.
  static const registeredAt = DateTimeColumn<ProjectUserRow>('registration');

  /// When the password was changed last.
  static const passwordUpdatedAt = DateTimeColumn<ProjectUserRow>(
    'passwordUpdate',
  );

  /// When the user was last seen. The server writes it at most once a day.
  static const accessedAt = DateTimeColumn<ProjectUserRow>('accessedAt');
}
