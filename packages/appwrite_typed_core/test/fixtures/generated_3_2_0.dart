import 'package:appwrite_typed_core/appwrite_typed_core.dart';

/// A family of failures as the generator of 3.2.0 wrote it. That it compiles
/// is the check: a package generated before must build on this core, so the
/// interfaces it implements get no new member.
sealed class GetPostException implements Exception {
  const GetPostException();
}

final class GetPostNoConnection extends GetPostException
    implements NoConnectionFailure {
  const GetPostNoConnection();
}

final class GetPostTimedOut extends GetPostException
    implements TimedOutFailure {
  const GetPostTimedOut();
}

final class GetPostNotFound extends GetPostException {
  const GetPostNotFound();
}

final class GetPostForbidden extends GetPostException
    implements ForbiddenFailure {
  const GetPostForbidden();
}

final class GetPostRateLimited extends GetPostException
    implements RateLimitedFailure {
  const GetPostRateLimited();
}

final class GetPostNotSignedIn extends GetPostException
    implements NotSignedInFailure {
  const GetPostNotSignedIn();
}

final class GetPostBlocked extends GetPostException implements BlockedFailure {
  const GetPostBlocked();
}

final class GetPostMalformedRow extends GetPostException
    implements MalformedFailure {
  const GetPostMalformedRow(this.failure);

  @override
  final MappingFailure failure;
}

final class GetPostServerError extends GetPostException
    implements ServerErrorFailure {
  const GetPostServerError(this.statusCode);

  @override
  final int statusCode;
}

final class GetPostUnexpected extends GetPostException
    implements UnexpectedFailure {
  const GetPostUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;
}
