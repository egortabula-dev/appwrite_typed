/// Why an operation of a repository did not succeed.
sealed class PlannerFailure implements Exception {
  const PlannerFailure();
}

/// The task or the project does not exist any more.
class NotFound extends PlannerFailure {
  const NotFound();
}

/// The signed-in member may not do this.
class AccessDenied extends PlannerFailure {
  const AccessDenied();
}

/// Yandex or our function did not accept the token.
class SignInRefused extends PlannerFailure {
  const SignInRefused();
}

/// Everything else.
class PlannerUnknownFailure extends PlannerFailure {
  const PlannerUnknownFailure(this.error);

  final Object error;
}
