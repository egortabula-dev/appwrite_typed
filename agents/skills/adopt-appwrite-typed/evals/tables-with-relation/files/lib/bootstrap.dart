import 'package:appwrite/appwrite.dart';
import 'package:orders_api_client/orders_api_client.dart';
import 'package:orders_repository/orders_repository.dart';

const appwriteEndpoint = String.fromEnvironment(
  'APPWRITE_ENDPOINT',
  defaultValue: 'https://appwrite.example.com/v1',
);
const appwriteProject = String.fromEnvironment(
  'APPWRITE_PROJECT',
  defaultValue: 'demo-project',
);
const appwriteDatabase = 'main';

/// Everything the widget tree needs from the outside world.
class Dependencies {
  const Dependencies({required this.ordersRepository});

  final OrdersRepository ordersRepository;
}

/// Builds the SDK client, the data layer and the repositories.
Dependencies bootstrap() {
  final client = Client()
    ..setEndpoint(appwriteEndpoint)
    ..setProject(appwriteProject);
  final tablesDB = TablesDB(client);

  final ordersApiClient = OrdersApiClient(
    tablesDB: tablesDB,
    databaseId: appwriteDatabase,
  );

  return Dependencies(
    ordersRepository: OrdersRepository(ordersApiClient: ordersApiClient),
  );
}
