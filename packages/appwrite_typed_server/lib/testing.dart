/// Test doubles for the SDK services the server clients stand on: a database
/// and a file storage in memory, and a base to write others with.
///
/// Not exported by `appwrite_typed_server.dart`: import it from tests.
library;

export 'src/testing/fake_service.dart';
export 'src/testing/fake_storage.dart';
export 'src/testing/fake_tables_db.dart';
