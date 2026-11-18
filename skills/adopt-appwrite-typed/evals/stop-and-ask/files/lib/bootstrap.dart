import 'package:appwrite/appwrite.dart';
import 'package:planner_api_client/planner_api_client.dart';
import 'package:planner_repository/planner_repository.dart';

const appwriteEndpoint = String.fromEnvironment(
  'APPWRITE_ENDPOINT',
  defaultValue: 'https://appwrite.example.com/v1',
);
const appwriteProject = String.fromEnvironment(
  'APPWRITE_PROJECT',
  defaultValue: 'demo-project',
);
const appwriteDatabase = 'planner';

/// Everything the widget tree needs from the outside world.
class Dependencies {
  const Dependencies({
    required this.sessionRepository,
    required this.tasksRepository,
  });

  final SessionRepository sessionRepository;
  final TasksRepository tasksRepository;
}

/// Builds the SDK client, the data layer and the repositories.
Dependencies bootstrap() {
  final client = Client()
    ..setEndpoint(appwriteEndpoint)
    ..setProject(appwriteProject);

  final sessionApiClient = SessionApiClient(
    account: Account(client),
    functions: Functions(client),
  );
  final tasksApiClient = TasksApiClient(
    tablesDB: TablesDB(client),
    databaseId: appwriteDatabase,
  );

  return Dependencies(
    sessionRepository: SessionRepository(sessionApiClient: sessionApiClient),
    tasksRepository: TasksRepository(tasksApiClient: tasksApiClient),
  );
}
