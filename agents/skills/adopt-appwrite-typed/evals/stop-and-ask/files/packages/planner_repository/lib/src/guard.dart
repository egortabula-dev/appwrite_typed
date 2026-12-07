import 'package:planner_api_client/planner_api_client.dart';
import 'package:planner_repository/src/failures.dart';

/// Runs [operation] and turns what the data layer throws into a
/// [PlannerFailure].
Future<T> guard<T>(Future<T> Function() operation) async {
  try {
    return await operation();
  } on RowNotFoundException {
    throw const NotFound();
  } on ForbiddenException {
    throw const AccessDenied();
  } on YandexSignInRefusedException {
    throw const SignInRefused();
  } on PlannerApiException catch (error) {
    throw PlannerUnknownFailure(error);
  }
}
