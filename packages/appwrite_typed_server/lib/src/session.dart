import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:dart_appwrite/enums.dart';

/// A session of an account. [I] is the type of the account id; the browser
/// is the one of the SDK `dart_appwrite`.
typedef AuthSession<I> = AccountSession<I, Browser>;
