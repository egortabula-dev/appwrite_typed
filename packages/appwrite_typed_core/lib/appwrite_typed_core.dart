/// What the typed clients of Appwrite have in common, on the device and on
/// the server: typed queries and operators of columns, pages of rows that
/// decode one by one, the failures every operation shares, observers and
/// retries.
///
/// It depends on no Appwrite SDK. `appwrite_typed` puts it to work with the
/// SDK for Flutter and `appwrite_typed_server` with the one for Dart.
library;

export 'src/account.dart';
export 'src/account_links.dart';
export 'src/appwrite_target.dart';
export 'src/async_outcome.dart';
export 'src/avatars.dart';
export 'src/call_retry.dart';
export 'src/call_timeout.dart';
export 'src/column_changes.dart';
export 'src/column_conversions.dart';
export 'src/column_operators.dart';
export 'src/column_rules.dart';
export 'src/enum_value.dart';
export 'src/executions.dart';
export 'src/failures.dart';
export 'src/file_exceptions.dart';
export 'src/files.dart';
export 'src/function_domain.dart';
export 'src/geometry.dart';
export 'src/json_text_hook.dart';
export 'src/locale.dart';
export 'src/mapping_failure.dart';
export 'src/new_related_row.dart';
export 'src/observer.dart' hide observeStream, safely;
export 'src/option_mapper.dart';
export 'src/own_enum_hook.dart';
export 'src/pages.dart';
export 'src/partial_list.dart';
export 'src/presences.dart';
export 'src/query.dart' hide SortKey, rowTestOf, sortKeyOf;
export 'src/related_id_hook.dart';
export 'src/row_permissions.dart';
export 'src/session.dart';
export 'src/subscriber_id.dart';
export 'src/team_ids.dart';
export 'src/teams.dart';
export 'src/stored_transactions.dart';
export 'src/transactions.dart';
export 'src/unique_row.dart';
export 'src/unknown_values.dart';
export 'src/user_photo.dart';
export 'src/users.dart';
export 'src/vector_exceptions.dart';
export 'src/vectors.dart' hide vectorOperationMaps;
export 'src/video_exceptions.dart';
export 'src/videos.dart';
