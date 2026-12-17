import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:test/test.dart';

// Every type of error the server knows is in one of four places: a failure
// recognises it by name, or one of the lists below has it. A type is judged
// by where the sources of the server throw it.

/// What a client can meet and reads by the status code: the failure the code
/// stands for says enough.
const _byStatus = {
  // 400 is `Rejected`, with the text of the server.
  'attribute_type_invalid', 'database_query_order_null',
  'database_query_out_of_range', 'document_invalid_structure',
  'document_missing_data', 'document_missing_payload', 'execution_in_progress',
  // `general_argument_invalid` is read by name too: for an id of a row no
  // row can have it is `NotFound` (`isNoSuchRow`), and 400 elsewhere.
  'general_bad_request', 'general_invalid_email',
  'general_invalid_phone', 'general_query_invalid',
  'project_invalid_failure_url', 'project_invalid_success_url',
  'project_provider_unsupported', 'relationship_value_invalid',
  'row_invalid_structure', 'row_missing_data', 'row_missing_payload',
  'storage_device_not_found', 'storage_file_empty',
  'storage_image_resolution_exceeded', 'storage_invalid_appwrite_id',
  'target_provider_invalid_type',
  'transaction_failed', 'transaction_invalid', 'transaction_not_ready',
  'user_email_disposable', 'user_email_free', 'user_email_not_canonical',
  'user_email_not_corporate', 'user_email_not_found', 'user_phone_not_verified',
  // Embeddings of VectorsDB: a text too long for the model.
  'general_embedding_text_too_long',
  // 401 and 403 are `Forbidden`. An account has `NotSignedIn` for a 401; a 403
  // there says the project is set up wrong, and is `Unexpected`.
  'general_access_forbidden', 'general_api_disabled',
  'general_resource_blocked', 'general_service_disabled',
  'general_unknown_origin',
  'user_api_key_and_session_set',
  'user_jwt_and_cookie_set',
  'user_jwt_invalid',
  // 404 is `NotFound` where there is one thing not to find.
  'avatar_not_found', 'user_identity_not_found', 'user_session_not_found',
  // 409 is `AlreadyExists`.
  'row_already_exists', 'user_already_exists',
  'user_email_already_exists', 'user_phone_already_exists',
  'user_target_already_exists',
  // 429 is `RateLimited`.
  'general_rate_limit_exceeded',
  // 500 and above are `ServerError`.
  'general_cache_unavailable', 'general_embedding_unavailable',
  'general_pwned_passwords_unavailable',
  'general_server_error', 'general_unknown', //
};

/// What a client can meet and leaves to `Unexpected`.
///
/// Every one of them must be listed in the README of the repository, with the
/// reason.
const _unexpected = {
  'collection_not_found', 'database_not_found', 'database_timeout',
  'general_resource_locked', 'general_route_not_found', 'project_not_found',
  'router_host_not_found', 'table_not_found',
  'user_authenticator_already_verified',
  'user_impersonation_read_only', 'user_jwt_creation_denied',
  'user_recovery_codes_not_found', //
};

/// What no client meets: it comes from what only a key or the console may do,
/// from services without a client here, or from nowhere in the server.
const _unmet = {
  // Schema, buckets, functions and topics are changed with a key.
  'ATTRIBUTE_TYPE_NOT_SUPPORTED', 'COLUMN_TYPE_NOT_SUPPORTED',
  'attribute_already_exists', 'attribute_default_unsupported',
  'attribute_format_unsupported', 'attribute_invalid_resize',
  'attribute_not_available', 'attribute_not_found', 'attribute_unknown',
  'attribute_value_invalid', 'build_already_completed', 'build_canceled',
  'build_failed', 'build_timeout', 'collection_already_exists',
  'column_already_exists',
  'column_default_unsupported', 'column_format_unsupported',
  'column_invalid_resize', 'column_not_available', 'column_not_found',
  'column_type_invalid', 'column_unknown', 'column_value_invalid',
  'database_already_exists', 'deployment_invalid_file_size',
  'function_already_exists', 'function_asynchronous_timeout',
  'function_entrypoint_missing', 'function_runtime_not_detected',
  'function_template_not_found', 'general_feature_unsupported',
  'storage_bucket_already_exists', 'table_already_exists',
  'topic_already_exists', //
  // The address of a function is opened past the clients.
  'function_execute_permission_missing',
  // Keys, the console and the settings of the server.
  'account_key_expired', 'api_key_expired', 'general_codes_disabled',
  'general_mock', 'general_provider_failure', 'general_region_access_denied',
  'general_usage_disabled', 'general_usage_not_ready',
  'project_already_exists', 'project_id_missing', 'project_key_expired',
  'project_region_unsupported', 'project_reserved_project',
  'project_smtp_config_invalid', 'project_template_default_deletion',
  'resource_already_exists', 'router_domain_not_configured',
  'user_anonymous_console_prohibited', 'user_console_count_exceeded',
  'user_email_not_whitelisted', 'user_id_missing', 'user_invalid_code',
  'user_ip_not_whitelisted', //
  // Signing in with an id token of OAuth2 has no method.
  'user_oauth2_token_invalid', //
  // Renditions and video profiles are made with a key or in the console:
  // the client of videos only reads and deletes renditions (FRL-753).
  'video_codec_disabled', 'video_codec_output_unsupported',
  'video_profile_already_exists', 'video_profile_not_found',
  'video_rendition_already_exists', //
  // Devices of account switching have no method yet (FRL-750).
  'user_device_not_found', 'user_device_session_not_found', //
  // The other pictures of Avatars have no method.
  'avatar_icon_not_found', 'avatar_image_not_found',
  'avatar_remote_url_failed', 'avatar_set_not_found',
  'avatar_svg_sanitization_failed', //
  // Tokens of files are made with a key; no part of a file is asked for.
  'storage_invalid_range', 'token_expired', 'token_not_found',
  'token_resource_type_invalid', //
  // Declared by the server and thrown nowhere in it.
  'general_attribute_query_limit_exceeded',
  'general_column_query_limit_exceeded', 'general_not_implemented',
  'general_protocol_unsupported', 'storage_file_not_public',
  'transaction_already_exists', 'user_deletion_prohibited',
  'user_password_mismatch', //
};

/// Whole services no client here has to do with: a new type of one of them
/// needs no look. The services of the clients are not here on purpose.
const _unmetServices = {
  'alert',
  'column_index',
  'escalation',
  'graphql',
  'health',
  'index',
  'insight',
  'installation', 'key', 'log', 'message', 'migration',
  'mock_number', 'monitor', 'organization', 'platform',
  'provider', 'report', 'repository', 'review', 'rule', 'schedule', 'site',
  'transfer', 'variable', 'webhook', //
};

/// What ends a subscription: any refusal of one is `WatchRejected`.
const _realtime = {
  'realtime_message_format_invalid', 'realtime_policy_violation',
  'realtime_too_many_connections', 'realtime_too_many_messages', //
};

/// The types the failures of the core and of the generated clients name.
///
/// The generated package of a function names the types of its own
/// refusals, not of the server: it is left out.
Set<String> _recognised() {
  final sources = [
    for (final root in ['lib', '../../examples'])
      for (final file in Directory(root).listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            file.path.contains('lib/src/') &&
            !file.path.contains('lib/src/generated/') &&
            !file.path.endsWith('.mapper.dart'))
          file.readAsStringSync(),
  ].join('\n');
  return {
    for (final match in RegExp(
      r"\btype(?::| case)\s*((?:'\w+'\s*(?:\|\|\s*)?)+)",
    ).allMatches(sources))
      for (final type in RegExp(r"'(\w+)'").allMatches(match[1]!)) type[1]!,
  };
}

void main() {
  final snapshot =
      jsonDecode(File('test/server_errors.json').readAsStringSync())
          as Map<String, dynamic>;
  final server = (snapshot['errors'] as Map<String, dynamic>)
      .cast<String, int>();
  final recognised = _recognised();
  final listed = {..._byStatus, ..._unexpected, ..._unmet, ..._realtime};

  bool isOfUnmetService(String type) =>
      _unmetServices.any((service) => type.startsWith('${service}_'));

  group('errors of the server', () {
    test('are those of the declared release line', () {
      expect(
        snapshot['appwrite'],
        startsWith('$appwriteServerVersion.'),
        reason:
            'Run `dart run tool/update_server_errors.dart <version>` with the '
            'latest version of the line.',
      );
    });

    test('have each been looked at', () {
      expect(
        server.keys.where(
          (type) =>
              !recognised.contains(type) &&
              !listed.contains(type) &&
              !isOfUnmetService(type),
        ),
        isEmpty,
        reason:
            'The server has errors this package knows nothing about. Find '
            'where its sources throw them. Give each a failure, or add it to '
            'a list of this file.',
      );
    });

    test('are all still there', () {
      expect(
        {...recognised, ...listed}.difference(server.keys.toSet()),
        isEmpty,
        reason: 'The server no longer has these errors.',
      );
      expect(
        _unmetServices.where(
          (service) => !server.keys.any((type) => type.startsWith(service)),
        ),
        isEmpty,
      );
    });

    test('are each in one place', () {
      final places = [recognised, _byStatus, _unexpected, _unmet, _realtime];
      expect(
        {...recognised, ...listed}.where(
          (type) => places.where((place) => place.contains(type)).length > 1,
        ),
        isEmpty,
      );
      expect(
        {..._byStatus, ..._unexpected, ..._unmet}.where(isOfUnmetService),
        isEmpty,
      );
    });

    test('that are read by the status have one the failures read', () {
      expect(
        _byStatus.where(
          (type) => switch (server[type]!) {
            400 || 401 || 403 || 404 || 409 || 429 => false,
            501 => true,
            final code => code < 500,
          },
        ),
        isEmpty,
      );
    });

    test('that are left to `Unexpected` are listed in the README', () {
      final readme = File('README.md').readAsStringSync();
      final section = readme.substring(
        readme.indexOf('### Уходит в `Unexpected`'),
      );
      expect(
        _unexpected.where(
          (type) => !section
              .substring(0, section.indexOf('\n## '))
              .contains('`$type`'),
        ),
        isEmpty,
      );
    });
  });
}
