/// Runs an Appwrite function in tests, with no Appwrite.
///
/// ```dart
/// import 'package:appwrite_functions_context/testing.dart';
///
/// final response = await FunctionTester(main).get('/health');
/// ```
library;

export 'src/testing/function_tester.dart';
