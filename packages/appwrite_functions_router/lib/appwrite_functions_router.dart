/// Router for Appwrite cloud functions in Dart.
///
/// Exports `appwrite_functions_context` too, so a function imports one
/// library.
library;

export 'package:appwrite_functions_context/appwrite_functions_context.dart';

export 'src/event_pattern.dart';
export 'src/function_router.dart';
export 'src/middleware.dart';
export 'src/path_pattern.dart';
export 'src/route_error.dart';
export 'src/route_request.dart';
export 'src/route_response.dart';
