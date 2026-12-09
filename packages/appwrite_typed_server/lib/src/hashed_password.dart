import 'package:dart_appwrite/enums.dart' as enums;
import 'package:fpdart/fpdart.dart';

/// A password hashed by another system, with what it takes to check it.
///
/// A user imported with one signs in with the original password; the
/// server keeps the hash as it is and never learns the password. Each case
/// is one algorithm Appwrite can check:
///
/// ```dart
/// users.import(
///   email: 'ann@example.com',
///   password: const BcryptHash(r'$2a$10$...'),
/// );
/// ```
sealed class HashedPassword {
  const HashedPassword(this.hash);

  /// The hash, in the form the algorithm writes it.
  final String hash;

  @override
  String toString() => '$runtimeType(hidden)';
}

/// An Argon2 hash in its encoded form, `$argon2i$v=19$m=...,t=...,p=...$...`:
/// the salt and the parameters are inside it.
final class Argon2Hash extends HashedPassword {
  /// Creates an [Argon2Hash].
  const Argon2Hash(super.hash);
}

/// A bcrypt hash, `$2a$...`, `$2b$...` or `$2y$...`: the cost and the salt
/// are inside it.
final class BcryptHash extends HashedPassword {
  /// Creates a [BcryptHash].
  const BcryptHash(super.hash);
}

/// An MD5 hash of the password, in hex, without a salt.
final class Md5Hash extends HashedPassword {
  /// Creates an [Md5Hash].
  const Md5Hash(super.hash);
}

/// A PHPass hash, `$P$...` or `$H$...`, as WordPress and phpBB store them.
final class PhpassHash extends HashedPassword {
  /// Creates a [PhpassHash].
  const PhpassHash(super.hash);
}

/// A scrypt hash in hex, with the parameters it was made with.
final class ScryptHash extends HashedPassword {
  /// Creates a [ScryptHash].
  const ScryptHash(
    super.hash, {
    required this.salt,
    required this.cpuCost,
    required this.memoryCost,
    required this.parallelism,
    required this.length,
  });

  /// The salt, as text.
  final String salt;

  /// The CPU and memory cost, `N`: a power of two such as 16384.
  final int cpuCost;

  /// The block size, `r`.
  final int memoryCost;

  /// The parallelism, `p`.
  final int parallelism;

  /// The length of the hash in bytes.
  final int length;
}

/// A hash made by the modified scrypt of Firebase Authentication, with the
/// parameters its export gives: everything in Base64.
final class ScryptModifiedHash extends HashedPassword {
  /// Creates a [ScryptModifiedHash].
  const ScryptModifiedHash(
    super.hash, {
    required this.salt,
    required this.saltSeparator,
    required this.signerKey,
  });

  /// The salt of the user.
  final String salt;

  /// The salt separator of the project.
  final String saltSeparator;

  /// The signer key of the project.
  final String signerKey;
}

/// A SHA hash of the password, in hex, without a salt.
final class ShaHash extends HashedPassword {
  /// Creates a [ShaHash]; without [version] the server takes SHA-256.
  const ShaHash(super.hash, {this.version = const Option.none()});

  /// Which SHA made the hash.
  final Option<enums.PasswordHash> version;
}
