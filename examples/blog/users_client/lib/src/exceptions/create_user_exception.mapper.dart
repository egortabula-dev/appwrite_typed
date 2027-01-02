// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'create_user_exception.dart';

class CreateUserExceptionMapper extends ClassMapperBase<CreateUserException> {
  CreateUserExceptionMapper._();

  static CreateUserExceptionMapper? _instance;
  static CreateUserExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateUserExceptionMapper._());
      CreateUserNoConnectionMapper.ensureInitialized();
      CreateUserTimedOutMapper.ensureInitialized();
      CreateUserInvalidValueMapper.ensureInitialized();
      CreateUserUniqueViolationMapper.ensureInitialized();
      CreateUserAlreadyExistsMapper.ensureInitialized();
      CreateUserForbiddenMapper.ensureInitialized();
      CreateUserRejectedMapper.ensureInitialized();
      CreateUserMalformedRowMapper.ensureInitialized();
      CreateUserRateLimitedMapper.ensureInitialized();
      CreateUserServerErrorMapper.ensureInitialized();
      CreateUserUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserException';

  @override
  final MappableFields<CreateUserException> fields = const {};

  static CreateUserException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('CreateUserException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserExceptionMappable {}

class CreateUserNoConnectionMapper
    extends ClassMapperBase<CreateUserNoConnection> {
  CreateUserNoConnectionMapper._();

  static CreateUserNoConnectionMapper? _instance;
  static CreateUserNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateUserNoConnectionMapper._());
      CreateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserNoConnection';

  @override
  final MappableFields<CreateUserNoConnection> fields = const {};

  static CreateUserNoConnection _instantiate(DecodingData data) {
    return CreateUserNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserNoConnectionMappable {
  @override
  String toString() {
    return CreateUserNoConnectionMapper.ensureInitialized().stringifyValue(
      this as CreateUserNoConnection,
    );
  }
}

class CreateUserTimedOutMapper extends ClassMapperBase<CreateUserTimedOut> {
  CreateUserTimedOutMapper._();

  static CreateUserTimedOutMapper? _instance;
  static CreateUserTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateUserTimedOutMapper._());
      CreateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserTimedOut';

  @override
  final MappableFields<CreateUserTimedOut> fields = const {};

  static CreateUserTimedOut _instantiate(DecodingData data) {
    return CreateUserTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserTimedOutMappable {
  @override
  String toString() {
    return CreateUserTimedOutMapper.ensureInitialized().stringifyValue(
      this as CreateUserTimedOut,
    );
  }
}

class CreateUserInvalidValueMapper
    extends ClassMapperBase<CreateUserInvalidValue> {
  CreateUserInvalidValueMapper._();

  static CreateUserInvalidValueMapper? _instance;
  static CreateUserInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateUserInvalidValueMapper._());
      CreateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserInvalidValue';

  static String _$column(CreateUserInvalidValue v) => v.column;
  static const Field<CreateUserInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(CreateUserInvalidValue v) => v.problem;
  static const Field<CreateUserInvalidValue, ValueProblem> _f$problem = Field(
    'problem',
    _$problem,
  );

  @override
  final MappableFields<CreateUserInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static CreateUserInvalidValue _instantiate(DecodingData data) {
    return CreateUserInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserInvalidValueMappable {
  @override
  String toString() {
    return CreateUserInvalidValueMapper.ensureInitialized().stringifyValue(
      this as CreateUserInvalidValue,
    );
  }
}

class CreateUserUniqueViolationMapper
    extends ClassMapperBase<CreateUserUniqueViolation> {
  CreateUserUniqueViolationMapper._();

  static CreateUserUniqueViolationMapper? _instance;
  static CreateUserUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateUserUniqueViolationMapper._(),
      );
      CreateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserUniqueViolation';

  @override
  final MappableFields<CreateUserUniqueViolation> fields = const {};

  static CreateUserUniqueViolation _instantiate(DecodingData data) {
    return CreateUserUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserUniqueViolationMappable {
  @override
  String toString() {
    return CreateUserUniqueViolationMapper.ensureInitialized().stringifyValue(
      this as CreateUserUniqueViolation,
    );
  }
}

class CreateUserAlreadyExistsMapper
    extends ClassMapperBase<CreateUserAlreadyExists> {
  CreateUserAlreadyExistsMapper._();

  static CreateUserAlreadyExistsMapper? _instance;
  static CreateUserAlreadyExistsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateUserAlreadyExistsMapper._(),
      );
      CreateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserAlreadyExists';

  @override
  final MappableFields<CreateUserAlreadyExists> fields = const {};

  static CreateUserAlreadyExists _instantiate(DecodingData data) {
    return CreateUserAlreadyExists();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserAlreadyExistsMappable {
  @override
  String toString() {
    return CreateUserAlreadyExistsMapper.ensureInitialized().stringifyValue(
      this as CreateUserAlreadyExists,
    );
  }
}

class CreateUserForbiddenMapper extends ClassMapperBase<CreateUserForbidden> {
  CreateUserForbiddenMapper._();

  static CreateUserForbiddenMapper? _instance;
  static CreateUserForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateUserForbiddenMapper._());
      CreateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserForbidden';

  @override
  final MappableFields<CreateUserForbidden> fields = const {};

  static CreateUserForbidden _instantiate(DecodingData data) {
    return CreateUserForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserForbiddenMappable {
  @override
  String toString() {
    return CreateUserForbiddenMapper.ensureInitialized().stringifyValue(
      this as CreateUserForbidden,
    );
  }
}

class CreateUserRejectedMapper extends ClassMapperBase<CreateUserRejected> {
  CreateUserRejectedMapper._();

  static CreateUserRejectedMapper? _instance;
  static CreateUserRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateUserRejectedMapper._());
      CreateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserRejected';

  static Option<String> _$message(CreateUserRejected v) => v.message;
  static const Field<CreateUserRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<CreateUserRejected> fields = const {
    #message: _f$message,
  };

  static CreateUserRejected _instantiate(DecodingData data) {
    return CreateUserRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserRejectedMappable {
  @override
  String toString() {
    return CreateUserRejectedMapper.ensureInitialized().stringifyValue(
      this as CreateUserRejected,
    );
  }
}

class CreateUserMalformedRowMapper
    extends ClassMapperBase<CreateUserMalformedRow> {
  CreateUserMalformedRowMapper._();

  static CreateUserMalformedRowMapper? _instance;
  static CreateUserMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateUserMalformedRowMapper._());
      CreateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserMalformedRow';

  static MappingFailure _$failure(CreateUserMalformedRow v) => v.failure;
  static const Field<CreateUserMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<CreateUserMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static CreateUserMalformedRow _instantiate(DecodingData data) {
    return CreateUserMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserMalformedRowMappable {
  @override
  String toString() {
    return CreateUserMalformedRowMapper.ensureInitialized().stringifyValue(
      this as CreateUserMalformedRow,
    );
  }
}

class CreateUserRateLimitedMapper
    extends ClassMapperBase<CreateUserRateLimited> {
  CreateUserRateLimitedMapper._();

  static CreateUserRateLimitedMapper? _instance;
  static CreateUserRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateUserRateLimitedMapper._());
      CreateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserRateLimited';

  @override
  final MappableFields<CreateUserRateLimited> fields = const {};

  static CreateUserRateLimited _instantiate(DecodingData data) {
    return CreateUserRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserRateLimitedMappable {
  @override
  String toString() {
    return CreateUserRateLimitedMapper.ensureInitialized().stringifyValue(
      this as CreateUserRateLimited,
    );
  }
}

class CreateUserServerErrorMapper
    extends ClassMapperBase<CreateUserServerError> {
  CreateUserServerErrorMapper._();

  static CreateUserServerErrorMapper? _instance;
  static CreateUserServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateUserServerErrorMapper._());
      CreateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserServerError';

  static int _$statusCode(CreateUserServerError v) => v.statusCode;
  static const Field<CreateUserServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<CreateUserServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static CreateUserServerError _instantiate(DecodingData data) {
    return CreateUserServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserServerErrorMappable {
  @override
  String toString() {
    return CreateUserServerErrorMapper.ensureInitialized().stringifyValue(
      this as CreateUserServerError,
    );
  }
}

class CreateUserUnexpectedMapper extends ClassMapperBase<CreateUserUnexpected> {
  CreateUserUnexpectedMapper._();

  static CreateUserUnexpectedMapper? _instance;
  static CreateUserUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateUserUnexpectedMapper._());
      CreateUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateUserUnexpected';

  static Object _$error(CreateUserUnexpected v) => v.error;
  static const Field<CreateUserUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(CreateUserUnexpected v) => v.stackTrace;
  static const Field<CreateUserUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<CreateUserUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static CreateUserUnexpected _instantiate(DecodingData data) {
    return CreateUserUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateUserUnexpectedMappable {
  @override
  String toString() {
    return CreateUserUnexpectedMapper.ensureInitialized().stringifyValue(
      this as CreateUserUnexpected,
    );
  }
}

