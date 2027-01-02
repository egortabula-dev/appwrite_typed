// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'create_store_exception.dart';

class CreateStoreExceptionMapper extends ClassMapperBase<CreateStoreException> {
  CreateStoreExceptionMapper._();

  static CreateStoreExceptionMapper? _instance;
  static CreateStoreExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateStoreExceptionMapper._());
      CreateStoreNoConnectionMapper.ensureInitialized();
      CreateStoreTimedOutMapper.ensureInitialized();
      CreateStoreInvalidValueMapper.ensureInitialized();
      CreateStoreUniqueViolationMapper.ensureInitialized();
      CreateStoreAlreadyExistsMapper.ensureInitialized();
      CreateStoreForbiddenMapper.ensureInitialized();
      CreateStoreRejectedMapper.ensureInitialized();
      CreateStoreMalformedRowMapper.ensureInitialized();
      CreateStoreRateLimitedMapper.ensureInitialized();
      CreateStoreServerErrorMapper.ensureInitialized();
      CreateStoreUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreException';

  @override
  final MappableFields<CreateStoreException> fields = const {};

  static CreateStoreException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('CreateStoreException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreExceptionMappable {}

class CreateStoreNoConnectionMapper
    extends ClassMapperBase<CreateStoreNoConnection> {
  CreateStoreNoConnectionMapper._();

  static CreateStoreNoConnectionMapper? _instance;
  static CreateStoreNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateStoreNoConnectionMapper._(),
      );
      CreateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreNoConnection';

  @override
  final MappableFields<CreateStoreNoConnection> fields = const {};

  static CreateStoreNoConnection _instantiate(DecodingData data) {
    return CreateStoreNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreNoConnectionMappable {
  @override
  String toString() {
    return CreateStoreNoConnectionMapper.ensureInitialized().stringifyValue(
      this as CreateStoreNoConnection,
    );
  }
}

class CreateStoreTimedOutMapper extends ClassMapperBase<CreateStoreTimedOut> {
  CreateStoreTimedOutMapper._();

  static CreateStoreTimedOutMapper? _instance;
  static CreateStoreTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateStoreTimedOutMapper._());
      CreateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreTimedOut';

  @override
  final MappableFields<CreateStoreTimedOut> fields = const {};

  static CreateStoreTimedOut _instantiate(DecodingData data) {
    return CreateStoreTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreTimedOutMappable {
  @override
  String toString() {
    return CreateStoreTimedOutMapper.ensureInitialized().stringifyValue(
      this as CreateStoreTimedOut,
    );
  }
}

class CreateStoreInvalidValueMapper
    extends ClassMapperBase<CreateStoreInvalidValue> {
  CreateStoreInvalidValueMapper._();

  static CreateStoreInvalidValueMapper? _instance;
  static CreateStoreInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateStoreInvalidValueMapper._(),
      );
      CreateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreInvalidValue';

  static String _$column(CreateStoreInvalidValue v) => v.column;
  static const Field<CreateStoreInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(CreateStoreInvalidValue v) => v.problem;
  static const Field<CreateStoreInvalidValue, ValueProblem> _f$problem = Field(
    'problem',
    _$problem,
  );

  @override
  final MappableFields<CreateStoreInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static CreateStoreInvalidValue _instantiate(DecodingData data) {
    return CreateStoreInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreInvalidValueMappable {
  @override
  String toString() {
    return CreateStoreInvalidValueMapper.ensureInitialized().stringifyValue(
      this as CreateStoreInvalidValue,
    );
  }
}

class CreateStoreUniqueViolationMapper
    extends ClassMapperBase<CreateStoreUniqueViolation> {
  CreateStoreUniqueViolationMapper._();

  static CreateStoreUniqueViolationMapper? _instance;
  static CreateStoreUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateStoreUniqueViolationMapper._(),
      );
      CreateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreUniqueViolation';

  @override
  final MappableFields<CreateStoreUniqueViolation> fields = const {};

  static CreateStoreUniqueViolation _instantiate(DecodingData data) {
    return CreateStoreUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreUniqueViolationMappable {
  @override
  String toString() {
    return CreateStoreUniqueViolationMapper.ensureInitialized().stringifyValue(
      this as CreateStoreUniqueViolation,
    );
  }
}

class CreateStoreAlreadyExistsMapper
    extends ClassMapperBase<CreateStoreAlreadyExists> {
  CreateStoreAlreadyExistsMapper._();

  static CreateStoreAlreadyExistsMapper? _instance;
  static CreateStoreAlreadyExistsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateStoreAlreadyExistsMapper._(),
      );
      CreateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreAlreadyExists';

  @override
  final MappableFields<CreateStoreAlreadyExists> fields = const {};

  static CreateStoreAlreadyExists _instantiate(DecodingData data) {
    return CreateStoreAlreadyExists();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreAlreadyExistsMappable {
  @override
  String toString() {
    return CreateStoreAlreadyExistsMapper.ensureInitialized().stringifyValue(
      this as CreateStoreAlreadyExists,
    );
  }
}

class CreateStoreForbiddenMapper extends ClassMapperBase<CreateStoreForbidden> {
  CreateStoreForbiddenMapper._();

  static CreateStoreForbiddenMapper? _instance;
  static CreateStoreForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateStoreForbiddenMapper._());
      CreateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreForbidden';

  @override
  final MappableFields<CreateStoreForbidden> fields = const {};

  static CreateStoreForbidden _instantiate(DecodingData data) {
    return CreateStoreForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreForbiddenMappable {
  @override
  String toString() {
    return CreateStoreForbiddenMapper.ensureInitialized().stringifyValue(
      this as CreateStoreForbidden,
    );
  }
}

class CreateStoreRejectedMapper extends ClassMapperBase<CreateStoreRejected> {
  CreateStoreRejectedMapper._();

  static CreateStoreRejectedMapper? _instance;
  static CreateStoreRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateStoreRejectedMapper._());
      CreateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreRejected';

  static Option<String> _$message(CreateStoreRejected v) => v.message;
  static const Field<CreateStoreRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<CreateStoreRejected> fields = const {
    #message: _f$message,
  };

  static CreateStoreRejected _instantiate(DecodingData data) {
    return CreateStoreRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreRejectedMappable {
  @override
  String toString() {
    return CreateStoreRejectedMapper.ensureInitialized().stringifyValue(
      this as CreateStoreRejected,
    );
  }
}

class CreateStoreMalformedRowMapper
    extends ClassMapperBase<CreateStoreMalformedRow> {
  CreateStoreMalformedRowMapper._();

  static CreateStoreMalformedRowMapper? _instance;
  static CreateStoreMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateStoreMalformedRowMapper._(),
      );
      CreateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreMalformedRow';

  static MappingFailure _$failure(CreateStoreMalformedRow v) => v.failure;
  static const Field<CreateStoreMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<CreateStoreMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static CreateStoreMalformedRow _instantiate(DecodingData data) {
    return CreateStoreMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreMalformedRowMappable {
  @override
  String toString() {
    return CreateStoreMalformedRowMapper.ensureInitialized().stringifyValue(
      this as CreateStoreMalformedRow,
    );
  }
}

class CreateStoreRateLimitedMapper
    extends ClassMapperBase<CreateStoreRateLimited> {
  CreateStoreRateLimitedMapper._();

  static CreateStoreRateLimitedMapper? _instance;
  static CreateStoreRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateStoreRateLimitedMapper._());
      CreateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreRateLimited';

  @override
  final MappableFields<CreateStoreRateLimited> fields = const {};

  static CreateStoreRateLimited _instantiate(DecodingData data) {
    return CreateStoreRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreRateLimitedMappable {
  @override
  String toString() {
    return CreateStoreRateLimitedMapper.ensureInitialized().stringifyValue(
      this as CreateStoreRateLimited,
    );
  }
}

class CreateStoreServerErrorMapper
    extends ClassMapperBase<CreateStoreServerError> {
  CreateStoreServerErrorMapper._();

  static CreateStoreServerErrorMapper? _instance;
  static CreateStoreServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateStoreServerErrorMapper._());
      CreateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreServerError';

  static int _$statusCode(CreateStoreServerError v) => v.statusCode;
  static const Field<CreateStoreServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<CreateStoreServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static CreateStoreServerError _instantiate(DecodingData data) {
    return CreateStoreServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreServerErrorMappable {
  @override
  String toString() {
    return CreateStoreServerErrorMapper.ensureInitialized().stringifyValue(
      this as CreateStoreServerError,
    );
  }
}

class CreateStoreUnexpectedMapper
    extends ClassMapperBase<CreateStoreUnexpected> {
  CreateStoreUnexpectedMapper._();

  static CreateStoreUnexpectedMapper? _instance;
  static CreateStoreUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateStoreUnexpectedMapper._());
      CreateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateStoreUnexpected';

  static Object _$error(CreateStoreUnexpected v) => v.error;
  static const Field<CreateStoreUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(CreateStoreUnexpected v) => v.stackTrace;
  static const Field<CreateStoreUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<CreateStoreUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static CreateStoreUnexpected _instantiate(DecodingData data) {
    return CreateStoreUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateStoreUnexpectedMappable {
  @override
  String toString() {
    return CreateStoreUnexpectedMapper.ensureInitialized().stringifyValue(
      this as CreateStoreUnexpected,
    );
  }
}

