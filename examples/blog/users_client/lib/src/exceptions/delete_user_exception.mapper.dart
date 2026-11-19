// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'delete_user_exception.dart';

class DeleteUserExceptionMapper extends ClassMapperBase<DeleteUserException> {
  DeleteUserExceptionMapper._();

  static DeleteUserExceptionMapper? _instance;
  static DeleteUserExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteUserExceptionMapper._());
      DeleteUserNoConnectionMapper.ensureInitialized();
      DeleteUserTimedOutMapper.ensureInitialized();
      DeleteUserNotFoundMapper.ensureInitialized();
      DeleteUserRestrictedMapper.ensureInitialized();
      DeleteUserForbiddenMapper.ensureInitialized();
      DeleteUserRateLimitedMapper.ensureInitialized();
      DeleteUserServerErrorMapper.ensureInitialized();
      DeleteUserUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteUserException';

  @override
  final MappableFields<DeleteUserException> fields = const {};

  static DeleteUserException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('DeleteUserException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteUserExceptionMappable {}

class DeleteUserNoConnectionMapper
    extends ClassMapperBase<DeleteUserNoConnection> {
  DeleteUserNoConnectionMapper._();

  static DeleteUserNoConnectionMapper? _instance;
  static DeleteUserNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteUserNoConnectionMapper._());
      DeleteUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteUserNoConnection';

  @override
  final MappableFields<DeleteUserNoConnection> fields = const {};

  static DeleteUserNoConnection _instantiate(DecodingData data) {
    return DeleteUserNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteUserNoConnectionMappable {
  @override
  String toString() {
    return DeleteUserNoConnectionMapper.ensureInitialized().stringifyValue(
      this as DeleteUserNoConnection,
    );
  }
}

class DeleteUserTimedOutMapper extends ClassMapperBase<DeleteUserTimedOut> {
  DeleteUserTimedOutMapper._();

  static DeleteUserTimedOutMapper? _instance;
  static DeleteUserTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteUserTimedOutMapper._());
      DeleteUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteUserTimedOut';

  @override
  final MappableFields<DeleteUserTimedOut> fields = const {};

  static DeleteUserTimedOut _instantiate(DecodingData data) {
    return DeleteUserTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteUserTimedOutMappable {
  @override
  String toString() {
    return DeleteUserTimedOutMapper.ensureInitialized().stringifyValue(
      this as DeleteUserTimedOut,
    );
  }
}

class DeleteUserNotFoundMapper extends ClassMapperBase<DeleteUserNotFound> {
  DeleteUserNotFoundMapper._();

  static DeleteUserNotFoundMapper? _instance;
  static DeleteUserNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteUserNotFoundMapper._());
      DeleteUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteUserNotFound';

  @override
  final MappableFields<DeleteUserNotFound> fields = const {};

  static DeleteUserNotFound _instantiate(DecodingData data) {
    return DeleteUserNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteUserNotFoundMappable {
  @override
  String toString() {
    return DeleteUserNotFoundMapper.ensureInitialized().stringifyValue(
      this as DeleteUserNotFound,
    );
  }
}

class DeleteUserRestrictedMapper extends ClassMapperBase<DeleteUserRestricted> {
  DeleteUserRestrictedMapper._();

  static DeleteUserRestrictedMapper? _instance;
  static DeleteUserRestrictedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteUserRestrictedMapper._());
      DeleteUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteUserRestricted';

  @override
  final MappableFields<DeleteUserRestricted> fields = const {};

  static DeleteUserRestricted _instantiate(DecodingData data) {
    return DeleteUserRestricted();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteUserRestrictedMappable {
  @override
  String toString() {
    return DeleteUserRestrictedMapper.ensureInitialized().stringifyValue(
      this as DeleteUserRestricted,
    );
  }
}

class DeleteUserForbiddenMapper extends ClassMapperBase<DeleteUserForbidden> {
  DeleteUserForbiddenMapper._();

  static DeleteUserForbiddenMapper? _instance;
  static DeleteUserForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteUserForbiddenMapper._());
      DeleteUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteUserForbidden';

  @override
  final MappableFields<DeleteUserForbidden> fields = const {};

  static DeleteUserForbidden _instantiate(DecodingData data) {
    return DeleteUserForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteUserForbiddenMappable {
  @override
  String toString() {
    return DeleteUserForbiddenMapper.ensureInitialized().stringifyValue(
      this as DeleteUserForbidden,
    );
  }
}

class DeleteUserRateLimitedMapper
    extends ClassMapperBase<DeleteUserRateLimited> {
  DeleteUserRateLimitedMapper._();

  static DeleteUserRateLimitedMapper? _instance;
  static DeleteUserRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteUserRateLimitedMapper._());
      DeleteUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteUserRateLimited';

  @override
  final MappableFields<DeleteUserRateLimited> fields = const {};

  static DeleteUserRateLimited _instantiate(DecodingData data) {
    return DeleteUserRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteUserRateLimitedMappable {
  @override
  String toString() {
    return DeleteUserRateLimitedMapper.ensureInitialized().stringifyValue(
      this as DeleteUserRateLimited,
    );
  }
}

class DeleteUserServerErrorMapper
    extends ClassMapperBase<DeleteUserServerError> {
  DeleteUserServerErrorMapper._();

  static DeleteUserServerErrorMapper? _instance;
  static DeleteUserServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteUserServerErrorMapper._());
      DeleteUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteUserServerError';

  static int _$statusCode(DeleteUserServerError v) => v.statusCode;
  static const Field<DeleteUserServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<DeleteUserServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static DeleteUserServerError _instantiate(DecodingData data) {
    return DeleteUserServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteUserServerErrorMappable {
  @override
  String toString() {
    return DeleteUserServerErrorMapper.ensureInitialized().stringifyValue(
      this as DeleteUserServerError,
    );
  }
}

class DeleteUserUnexpectedMapper extends ClassMapperBase<DeleteUserUnexpected> {
  DeleteUserUnexpectedMapper._();

  static DeleteUserUnexpectedMapper? _instance;
  static DeleteUserUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteUserUnexpectedMapper._());
      DeleteUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteUserUnexpected';

  static Object _$error(DeleteUserUnexpected v) => v.error;
  static const Field<DeleteUserUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(DeleteUserUnexpected v) => v.stackTrace;
  static const Field<DeleteUserUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<DeleteUserUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static DeleteUserUnexpected _instantiate(DecodingData data) {
    return DeleteUserUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteUserUnexpectedMappable {
  @override
  String toString() {
    return DeleteUserUnexpectedMapper.ensureInitialized().stringifyValue(
      this as DeleteUserUnexpected,
    );
  }
}

