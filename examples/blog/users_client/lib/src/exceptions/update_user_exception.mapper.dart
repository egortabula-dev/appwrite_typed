// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'update_user_exception.dart';

class UpdateUserExceptionMapper extends ClassMapperBase<UpdateUserException> {
  UpdateUserExceptionMapper._();

  static UpdateUserExceptionMapper? _instance;
  static UpdateUserExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserExceptionMapper._());
      UpdateUserNoConnectionMapper.ensureInitialized();
      UpdateUserTimedOutMapper.ensureInitialized();
      UpdateUserNothingToUpdateMapper.ensureInitialized();
      UpdateUserInvalidValueMapper.ensureInitialized();
      UpdateUserNotFoundMapper.ensureInitialized();
      UpdateUserUniqueViolationMapper.ensureInitialized();
      UpdateUserConflictMapper.ensureInitialized();
      UpdateUserForbiddenMapper.ensureInitialized();
      UpdateUserRejectedMapper.ensureInitialized();
      UpdateUserMalformedRowMapper.ensureInitialized();
      UpdateUserRateLimitedMapper.ensureInitialized();
      UpdateUserServerErrorMapper.ensureInitialized();
      UpdateUserUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserException';

  @override
  final MappableFields<UpdateUserException> fields = const {};

  static UpdateUserException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('UpdateUserException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserExceptionMappable {}

class UpdateUserNoConnectionMapper
    extends ClassMapperBase<UpdateUserNoConnection> {
  UpdateUserNoConnectionMapper._();

  static UpdateUserNoConnectionMapper? _instance;
  static UpdateUserNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserNoConnectionMapper._());
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserNoConnection';

  @override
  final MappableFields<UpdateUserNoConnection> fields = const {};

  static UpdateUserNoConnection _instantiate(DecodingData data) {
    return UpdateUserNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserNoConnectionMappable {
  @override
  String toString() {
    return UpdateUserNoConnectionMapper.ensureInitialized().stringifyValue(
      this as UpdateUserNoConnection,
    );
  }
}

class UpdateUserTimedOutMapper extends ClassMapperBase<UpdateUserTimedOut> {
  UpdateUserTimedOutMapper._();

  static UpdateUserTimedOutMapper? _instance;
  static UpdateUserTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserTimedOutMapper._());
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserTimedOut';

  @override
  final MappableFields<UpdateUserTimedOut> fields = const {};

  static UpdateUserTimedOut _instantiate(DecodingData data) {
    return UpdateUserTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserTimedOutMappable {
  @override
  String toString() {
    return UpdateUserTimedOutMapper.ensureInitialized().stringifyValue(
      this as UpdateUserTimedOut,
    );
  }
}

class UpdateUserNothingToUpdateMapper
    extends ClassMapperBase<UpdateUserNothingToUpdate> {
  UpdateUserNothingToUpdateMapper._();

  static UpdateUserNothingToUpdateMapper? _instance;
  static UpdateUserNothingToUpdateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateUserNothingToUpdateMapper._(),
      );
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserNothingToUpdate';

  @override
  final MappableFields<UpdateUserNothingToUpdate> fields = const {};

  static UpdateUserNothingToUpdate _instantiate(DecodingData data) {
    return UpdateUserNothingToUpdate();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserNothingToUpdateMappable {
  @override
  String toString() {
    return UpdateUserNothingToUpdateMapper.ensureInitialized().stringifyValue(
      this as UpdateUserNothingToUpdate,
    );
  }
}

class UpdateUserInvalidValueMapper
    extends ClassMapperBase<UpdateUserInvalidValue> {
  UpdateUserInvalidValueMapper._();

  static UpdateUserInvalidValueMapper? _instance;
  static UpdateUserInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserInvalidValueMapper._());
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserInvalidValue';

  static String _$column(UpdateUserInvalidValue v) => v.column;
  static const Field<UpdateUserInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(UpdateUserInvalidValue v) => v.problem;
  static const Field<UpdateUserInvalidValue, ValueProblem> _f$problem = Field(
    'problem',
    _$problem,
  );

  @override
  final MappableFields<UpdateUserInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static UpdateUserInvalidValue _instantiate(DecodingData data) {
    return UpdateUserInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserInvalidValueMappable {
  @override
  String toString() {
    return UpdateUserInvalidValueMapper.ensureInitialized().stringifyValue(
      this as UpdateUserInvalidValue,
    );
  }
}

class UpdateUserNotFoundMapper extends ClassMapperBase<UpdateUserNotFound> {
  UpdateUserNotFoundMapper._();

  static UpdateUserNotFoundMapper? _instance;
  static UpdateUserNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserNotFoundMapper._());
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserNotFound';

  @override
  final MappableFields<UpdateUserNotFound> fields = const {};

  static UpdateUserNotFound _instantiate(DecodingData data) {
    return UpdateUserNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserNotFoundMappable {
  @override
  String toString() {
    return UpdateUserNotFoundMapper.ensureInitialized().stringifyValue(
      this as UpdateUserNotFound,
    );
  }
}

class UpdateUserUniqueViolationMapper
    extends ClassMapperBase<UpdateUserUniqueViolation> {
  UpdateUserUniqueViolationMapper._();

  static UpdateUserUniqueViolationMapper? _instance;
  static UpdateUserUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateUserUniqueViolationMapper._(),
      );
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserUniqueViolation';

  @override
  final MappableFields<UpdateUserUniqueViolation> fields = const {};

  static UpdateUserUniqueViolation _instantiate(DecodingData data) {
    return UpdateUserUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserUniqueViolationMappable {
  @override
  String toString() {
    return UpdateUserUniqueViolationMapper.ensureInitialized().stringifyValue(
      this as UpdateUserUniqueViolation,
    );
  }
}

class UpdateUserConflictMapper extends ClassMapperBase<UpdateUserConflict> {
  UpdateUserConflictMapper._();

  static UpdateUserConflictMapper? _instance;
  static UpdateUserConflictMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserConflictMapper._());
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserConflict';

  @override
  final MappableFields<UpdateUserConflict> fields = const {};

  static UpdateUserConflict _instantiate(DecodingData data) {
    return UpdateUserConflict();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserConflictMappable {
  @override
  String toString() {
    return UpdateUserConflictMapper.ensureInitialized().stringifyValue(
      this as UpdateUserConflict,
    );
  }
}

class UpdateUserForbiddenMapper extends ClassMapperBase<UpdateUserForbidden> {
  UpdateUserForbiddenMapper._();

  static UpdateUserForbiddenMapper? _instance;
  static UpdateUserForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserForbiddenMapper._());
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserForbidden';

  @override
  final MappableFields<UpdateUserForbidden> fields = const {};

  static UpdateUserForbidden _instantiate(DecodingData data) {
    return UpdateUserForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserForbiddenMappable {
  @override
  String toString() {
    return UpdateUserForbiddenMapper.ensureInitialized().stringifyValue(
      this as UpdateUserForbidden,
    );
  }
}

class UpdateUserRejectedMapper extends ClassMapperBase<UpdateUserRejected> {
  UpdateUserRejectedMapper._();

  static UpdateUserRejectedMapper? _instance;
  static UpdateUserRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserRejectedMapper._());
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserRejected';

  static Option<String> _$message(UpdateUserRejected v) => v.message;
  static const Field<UpdateUserRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<UpdateUserRejected> fields = const {
    #message: _f$message,
  };

  static UpdateUserRejected _instantiate(DecodingData data) {
    return UpdateUserRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserRejectedMappable {
  @override
  String toString() {
    return UpdateUserRejectedMapper.ensureInitialized().stringifyValue(
      this as UpdateUserRejected,
    );
  }
}

class UpdateUserMalformedRowMapper
    extends ClassMapperBase<UpdateUserMalformedRow> {
  UpdateUserMalformedRowMapper._();

  static UpdateUserMalformedRowMapper? _instance;
  static UpdateUserMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserMalformedRowMapper._());
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserMalformedRow';

  static MappingFailure _$failure(UpdateUserMalformedRow v) => v.failure;
  static const Field<UpdateUserMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<UpdateUserMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static UpdateUserMalformedRow _instantiate(DecodingData data) {
    return UpdateUserMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserMalformedRowMappable {
  @override
  String toString() {
    return UpdateUserMalformedRowMapper.ensureInitialized().stringifyValue(
      this as UpdateUserMalformedRow,
    );
  }
}

class UpdateUserRateLimitedMapper
    extends ClassMapperBase<UpdateUserRateLimited> {
  UpdateUserRateLimitedMapper._();

  static UpdateUserRateLimitedMapper? _instance;
  static UpdateUserRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserRateLimitedMapper._());
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserRateLimited';

  @override
  final MappableFields<UpdateUserRateLimited> fields = const {};

  static UpdateUserRateLimited _instantiate(DecodingData data) {
    return UpdateUserRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserRateLimitedMappable {
  @override
  String toString() {
    return UpdateUserRateLimitedMapper.ensureInitialized().stringifyValue(
      this as UpdateUserRateLimited,
    );
  }
}

class UpdateUserServerErrorMapper
    extends ClassMapperBase<UpdateUserServerError> {
  UpdateUserServerErrorMapper._();

  static UpdateUserServerErrorMapper? _instance;
  static UpdateUserServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserServerErrorMapper._());
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserServerError';

  static int _$statusCode(UpdateUserServerError v) => v.statusCode;
  static const Field<UpdateUserServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<UpdateUserServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static UpdateUserServerError _instantiate(DecodingData data) {
    return UpdateUserServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserServerErrorMappable {
  @override
  String toString() {
    return UpdateUserServerErrorMapper.ensureInitialized().stringifyValue(
      this as UpdateUserServerError,
    );
  }
}

class UpdateUserUnexpectedMapper extends ClassMapperBase<UpdateUserUnexpected> {
  UpdateUserUnexpectedMapper._();

  static UpdateUserUnexpectedMapper? _instance;
  static UpdateUserUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateUserUnexpectedMapper._());
      UpdateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateUserUnexpected';

  static Object _$error(UpdateUserUnexpected v) => v.error;
  static const Field<UpdateUserUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(UpdateUserUnexpected v) => v.stackTrace;
  static const Field<UpdateUserUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<UpdateUserUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static UpdateUserUnexpected _instantiate(DecodingData data) {
    return UpdateUserUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateUserUnexpectedMappable {
  @override
  String toString() {
    return UpdateUserUnexpectedMapper.ensureInitialized().stringifyValue(
      this as UpdateUserUnexpected,
    );
  }
}

