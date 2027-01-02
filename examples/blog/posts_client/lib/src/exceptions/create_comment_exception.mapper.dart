// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'create_comment_exception.dart';

class CreateCommentExceptionMapper
    extends ClassMapperBase<CreateCommentException> {
  CreateCommentExceptionMapper._();

  static CreateCommentExceptionMapper? _instance;
  static CreateCommentExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateCommentExceptionMapper._());
      CreateCommentNoConnectionMapper.ensureInitialized();
      CreateCommentTimedOutMapper.ensureInitialized();
      CreateCommentInvalidValueMapper.ensureInitialized();
      CreateCommentUniqueViolationMapper.ensureInitialized();
      CreateCommentAlreadyExistsMapper.ensureInitialized();
      CreateCommentForbiddenMapper.ensureInitialized();
      CreateCommentRejectedMapper.ensureInitialized();
      CreateCommentMalformedRowMapper.ensureInitialized();
      CreateCommentRateLimitedMapper.ensureInitialized();
      CreateCommentServerErrorMapper.ensureInitialized();
      CreateCommentUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentException';

  @override
  final MappableFields<CreateCommentException> fields = const {};

  static CreateCommentException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('CreateCommentException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentExceptionMappable {}

class CreateCommentNoConnectionMapper
    extends ClassMapperBase<CreateCommentNoConnection> {
  CreateCommentNoConnectionMapper._();

  static CreateCommentNoConnectionMapper? _instance;
  static CreateCommentNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateCommentNoConnectionMapper._(),
      );
      CreateCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentNoConnection';

  @override
  final MappableFields<CreateCommentNoConnection> fields = const {};

  static CreateCommentNoConnection _instantiate(DecodingData data) {
    return CreateCommentNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentNoConnectionMappable {
  @override
  String toString() {
    return CreateCommentNoConnectionMapper.ensureInitialized().stringifyValue(
      this as CreateCommentNoConnection,
    );
  }
}

class CreateCommentTimedOutMapper
    extends ClassMapperBase<CreateCommentTimedOut> {
  CreateCommentTimedOutMapper._();

  static CreateCommentTimedOutMapper? _instance;
  static CreateCommentTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateCommentTimedOutMapper._());
      CreateCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentTimedOut';

  @override
  final MappableFields<CreateCommentTimedOut> fields = const {};

  static CreateCommentTimedOut _instantiate(DecodingData data) {
    return CreateCommentTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentTimedOutMappable {
  @override
  String toString() {
    return CreateCommentTimedOutMapper.ensureInitialized().stringifyValue(
      this as CreateCommentTimedOut,
    );
  }
}

class CreateCommentInvalidValueMapper
    extends ClassMapperBase<CreateCommentInvalidValue> {
  CreateCommentInvalidValueMapper._();

  static CreateCommentInvalidValueMapper? _instance;
  static CreateCommentInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateCommentInvalidValueMapper._(),
      );
      CreateCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentInvalidValue';

  static String _$column(CreateCommentInvalidValue v) => v.column;
  static const Field<CreateCommentInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(CreateCommentInvalidValue v) => v.problem;
  static const Field<CreateCommentInvalidValue, ValueProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<CreateCommentInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static CreateCommentInvalidValue _instantiate(DecodingData data) {
    return CreateCommentInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentInvalidValueMappable {
  @override
  String toString() {
    return CreateCommentInvalidValueMapper.ensureInitialized().stringifyValue(
      this as CreateCommentInvalidValue,
    );
  }
}

class CreateCommentUniqueViolationMapper
    extends ClassMapperBase<CreateCommentUniqueViolation> {
  CreateCommentUniqueViolationMapper._();

  static CreateCommentUniqueViolationMapper? _instance;
  static CreateCommentUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateCommentUniqueViolationMapper._(),
      );
      CreateCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentUniqueViolation';

  @override
  final MappableFields<CreateCommentUniqueViolation> fields = const {};

  static CreateCommentUniqueViolation _instantiate(DecodingData data) {
    return CreateCommentUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentUniqueViolationMappable {
  @override
  String toString() {
    return CreateCommentUniqueViolationMapper.ensureInitialized()
        .stringifyValue(this as CreateCommentUniqueViolation);
  }
}

class CreateCommentAlreadyExistsMapper
    extends ClassMapperBase<CreateCommentAlreadyExists> {
  CreateCommentAlreadyExistsMapper._();

  static CreateCommentAlreadyExistsMapper? _instance;
  static CreateCommentAlreadyExistsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateCommentAlreadyExistsMapper._(),
      );
      CreateCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentAlreadyExists';

  @override
  final MappableFields<CreateCommentAlreadyExists> fields = const {};

  static CreateCommentAlreadyExists _instantiate(DecodingData data) {
    return CreateCommentAlreadyExists();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentAlreadyExistsMappable {
  @override
  String toString() {
    return CreateCommentAlreadyExistsMapper.ensureInitialized().stringifyValue(
      this as CreateCommentAlreadyExists,
    );
  }
}

class CreateCommentForbiddenMapper
    extends ClassMapperBase<CreateCommentForbidden> {
  CreateCommentForbiddenMapper._();

  static CreateCommentForbiddenMapper? _instance;
  static CreateCommentForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateCommentForbiddenMapper._());
      CreateCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentForbidden';

  @override
  final MappableFields<CreateCommentForbidden> fields = const {};

  static CreateCommentForbidden _instantiate(DecodingData data) {
    return CreateCommentForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentForbiddenMappable {
  @override
  String toString() {
    return CreateCommentForbiddenMapper.ensureInitialized().stringifyValue(
      this as CreateCommentForbidden,
    );
  }
}

class CreateCommentRejectedMapper
    extends ClassMapperBase<CreateCommentRejected> {
  CreateCommentRejectedMapper._();

  static CreateCommentRejectedMapper? _instance;
  static CreateCommentRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateCommentRejectedMapper._());
      CreateCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentRejected';

  static Option<String> _$message(CreateCommentRejected v) => v.message;
  static const Field<CreateCommentRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<CreateCommentRejected> fields = const {
    #message: _f$message,
  };

  static CreateCommentRejected _instantiate(DecodingData data) {
    return CreateCommentRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentRejectedMappable {
  @override
  String toString() {
    return CreateCommentRejectedMapper.ensureInitialized().stringifyValue(
      this as CreateCommentRejected,
    );
  }
}

class CreateCommentMalformedRowMapper
    extends ClassMapperBase<CreateCommentMalformedRow> {
  CreateCommentMalformedRowMapper._();

  static CreateCommentMalformedRowMapper? _instance;
  static CreateCommentMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateCommentMalformedRowMapper._(),
      );
      CreateCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentMalformedRow';

  static MappingFailure _$failure(CreateCommentMalformedRow v) => v.failure;
  static const Field<CreateCommentMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<CreateCommentMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static CreateCommentMalformedRow _instantiate(DecodingData data) {
    return CreateCommentMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentMalformedRowMappable {
  @override
  String toString() {
    return CreateCommentMalformedRowMapper.ensureInitialized().stringifyValue(
      this as CreateCommentMalformedRow,
    );
  }
}

class CreateCommentRateLimitedMapper
    extends ClassMapperBase<CreateCommentRateLimited> {
  CreateCommentRateLimitedMapper._();

  static CreateCommentRateLimitedMapper? _instance;
  static CreateCommentRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateCommentRateLimitedMapper._(),
      );
      CreateCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentRateLimited';

  @override
  final MappableFields<CreateCommentRateLimited> fields = const {};

  static CreateCommentRateLimited _instantiate(DecodingData data) {
    return CreateCommentRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentRateLimitedMappable {
  @override
  String toString() {
    return CreateCommentRateLimitedMapper.ensureInitialized().stringifyValue(
      this as CreateCommentRateLimited,
    );
  }
}

class CreateCommentServerErrorMapper
    extends ClassMapperBase<CreateCommentServerError> {
  CreateCommentServerErrorMapper._();

  static CreateCommentServerErrorMapper? _instance;
  static CreateCommentServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateCommentServerErrorMapper._(),
      );
      CreateCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentServerError';

  static int _$statusCode(CreateCommentServerError v) => v.statusCode;
  static const Field<CreateCommentServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<CreateCommentServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static CreateCommentServerError _instantiate(DecodingData data) {
    return CreateCommentServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentServerErrorMappable {
  @override
  String toString() {
    return CreateCommentServerErrorMapper.ensureInitialized().stringifyValue(
      this as CreateCommentServerError,
    );
  }
}

class CreateCommentUnexpectedMapper
    extends ClassMapperBase<CreateCommentUnexpected> {
  CreateCommentUnexpectedMapper._();

  static CreateCommentUnexpectedMapper? _instance;
  static CreateCommentUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateCommentUnexpectedMapper._(),
      );
      CreateCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateCommentUnexpected';

  static Object _$error(CreateCommentUnexpected v) => v.error;
  static const Field<CreateCommentUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(CreateCommentUnexpected v) => v.stackTrace;
  static const Field<CreateCommentUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<CreateCommentUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static CreateCommentUnexpected _instantiate(DecodingData data) {
    return CreateCommentUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateCommentUnexpectedMappable {
  @override
  String toString() {
    return CreateCommentUnexpectedMapper.ensureInitialized().stringifyValue(
      this as CreateCommentUnexpected,
    );
  }
}

