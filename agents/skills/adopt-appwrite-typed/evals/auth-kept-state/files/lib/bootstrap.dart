import 'package:appwrite/appwrite.dart';
import 'package:auth_api_client/auth_api_client.dart';
import 'package:auth_repository/auth_repository.dart';
import 'package:cabinet_app/user_cache/prefs_user_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

const appwriteEndpoint = String.fromEnvironment(
  'APPWRITE_ENDPOINT',
  defaultValue: 'https://appwrite.example.com/v1',
);
const appwriteProject = String.fromEnvironment(
  'APPWRITE_PROJECT',
  defaultValue: 'demo-project',
);

/// Where the link of the recovery email brings the user back. The host is
/// registered as a platform of the project.
const passwordRecoveryUrl = 'https://cabinet.example.com/recovery';

/// Everything the widget tree needs from the outside world.
class Dependencies {
  const Dependencies({required this.authRepository});

  final AuthRepository authRepository;
}

/// Builds the SDK client, the data layer and the repositories.
Future<Dependencies> bootstrap() async {
  final client = Client()
    ..setEndpoint(appwriteEndpoint)
    ..setProject(appwriteProject);
  final preferences = await SharedPreferences.getInstance();

  final authApiClient = AuthApiClient(
    account: Account(client),
    recoveryUrl: passwordRecoveryUrl,
  );

  return Dependencies(
    authRepository: AuthRepository(
      authApiClient: authApiClient,
      userCache: PrefsUserCache(preferences),
    ),
  );
}
