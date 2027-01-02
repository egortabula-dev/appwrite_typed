// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'create_post_exception.dart';

class CreatePostExceptionMapper extends ClassMapperBase<CreatePostException> {
  CreatePostExceptionMapper._();

  static CreatePostExceptionMapper? _instance;
  static CreatePostExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreatePostExceptionMapper._());
      CreatePostNoConnectionMapper.ensureInitialized();
      CreatePostTimedOutMapper.ensureInitialized();
      CreatePostInvalidValueMapper.ensureInitialized();
      CreatePostUniqueViolationMapper.ensureInitialized();
      CreatePostAlreadyExistsMapper.ensureInitialized();
      CreatePostForbiddenMapper.ensureInitialized();
      CreatePostRejectedMapper.ensureInitialized();
      CreatePostMalformedRowMapper.ensureInitialized();
      CreatePostRateLimitedMapper.ensureInitialized();
      CreatePostServerErrorMapper.ensureInitialized();
      CreatePostUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostException';

  @override
  final MappableFields<CreatePostException> fields = const {};

  static CreatePostException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('CreatePostException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostExceptionMappable {}

class CreatePostNoConnectionMapper
    extends ClassMapperBase<CreatePostNoConnection> {
  CreatePostNoConnectionMapper._();

  static CreatePostNoConnectionMapper? _instance;
  static CreatePostNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreatePostNoConnectionMapper._());
      CreatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostNoConnection';

  @override
  final MappableFields<CreatePostNoConnection> fields = const {};

  static CreatePostNoConnection _instantiate(DecodingData data) {
    return CreatePostNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostNoConnectionMappable {
  @override
  String toString() {
    return CreatePostNoConnectionMapper.ensureInitialized().stringifyValue(
      this as CreatePostNoConnection,
    );
  }
}

class CreatePostTimedOutMapper extends ClassMapperBase<CreatePostTimedOut> {
  CreatePostTimedOutMapper._();

  static CreatePostTimedOutMapper? _instance;
  static CreatePostTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreatePostTimedOutMapper._());
      CreatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostTimedOut';

  @override
  final MappableFields<CreatePostTimedOut> fields = const {};

  static CreatePostTimedOut _instantiate(DecodingData data) {
    return CreatePostTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostTimedOutMappable {
  @override
  String toString() {
    return CreatePostTimedOutMapper.ensureInitialized().stringifyValue(
      this as CreatePostTimedOut,
    );
  }
}

class CreatePostInvalidValueMapper
    extends ClassMapperBase<CreatePostInvalidValue> {
  CreatePostInvalidValueMapper._();

  static CreatePostInvalidValueMapper? _instance;
  static CreatePostInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreatePostInvalidValueMapper._());
      CreatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostInvalidValue';

  static String _$column(CreatePostInvalidValue v) => v.column;
  static const Field<CreatePostInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(CreatePostInvalidValue v) => v.problem;
  static const Field<CreatePostInvalidValue, ValueProblem> _f$problem = Field(
    'problem',
    _$problem,
  );

  @override
  final MappableFields<CreatePostInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static CreatePostInvalidValue _instantiate(DecodingData data) {
    return CreatePostInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostInvalidValueMappable {
  @override
  String toString() {
    return CreatePostInvalidValueMapper.ensureInitialized().stringifyValue(
      this as CreatePostInvalidValue,
    );
  }
}

class CreatePostUniqueViolationMapper
    extends ClassMapperBase<CreatePostUniqueViolation> {
  CreatePostUniqueViolationMapper._();

  static CreatePostUniqueViolationMapper? _instance;
  static CreatePostUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreatePostUniqueViolationMapper._(),
      );
      CreatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostUniqueViolation';

  @override
  final MappableFields<CreatePostUniqueViolation> fields = const {};

  static CreatePostUniqueViolation _instantiate(DecodingData data) {
    return CreatePostUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostUniqueViolationMappable {
  @override
  String toString() {
    return CreatePostUniqueViolationMapper.ensureInitialized().stringifyValue(
      this as CreatePostUniqueViolation,
    );
  }
}

class CreatePostAlreadyExistsMapper
    extends ClassMapperBase<CreatePostAlreadyExists> {
  CreatePostAlreadyExistsMapper._();

  static CreatePostAlreadyExistsMapper? _instance;
  static CreatePostAlreadyExistsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreatePostAlreadyExistsMapper._(),
      );
      CreatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostAlreadyExists';

  @override
  final MappableFields<CreatePostAlreadyExists> fields = const {};

  static CreatePostAlreadyExists _instantiate(DecodingData data) {
    return CreatePostAlreadyExists();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostAlreadyExistsMappable {
  @override
  String toString() {
    return CreatePostAlreadyExistsMapper.ensureInitialized().stringifyValue(
      this as CreatePostAlreadyExists,
    );
  }
}

class CreatePostForbiddenMapper extends ClassMapperBase<CreatePostForbidden> {
  CreatePostForbiddenMapper._();

  static CreatePostForbiddenMapper? _instance;
  static CreatePostForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreatePostForbiddenMapper._());
      CreatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostForbidden';

  @override
  final MappableFields<CreatePostForbidden> fields = const {};

  static CreatePostForbidden _instantiate(DecodingData data) {
    return CreatePostForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostForbiddenMappable {
  @override
  String toString() {
    return CreatePostForbiddenMapper.ensureInitialized().stringifyValue(
      this as CreatePostForbidden,
    );
  }
}

class CreatePostRejectedMapper extends ClassMapperBase<CreatePostRejected> {
  CreatePostRejectedMapper._();

  static CreatePostRejectedMapper? _instance;
  static CreatePostRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreatePostRejectedMapper._());
      CreatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostRejected';

  static Option<String> _$message(CreatePostRejected v) => v.message;
  static const Field<CreatePostRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<CreatePostRejected> fields = const {
    #message: _f$message,
  };

  static CreatePostRejected _instantiate(DecodingData data) {
    return CreatePostRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostRejectedMappable {
  @override
  String toString() {
    return CreatePostRejectedMapper.ensureInitialized().stringifyValue(
      this as CreatePostRejected,
    );
  }
}

class CreatePostMalformedRowMapper
    extends ClassMapperBase<CreatePostMalformedRow> {
  CreatePostMalformedRowMapper._();

  static CreatePostMalformedRowMapper? _instance;
  static CreatePostMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreatePostMalformedRowMapper._());
      CreatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostMalformedRow';

  static MappingFailure _$failure(CreatePostMalformedRow v) => v.failure;
  static const Field<CreatePostMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<CreatePostMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static CreatePostMalformedRow _instantiate(DecodingData data) {
    return CreatePostMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostMalformedRowMappable {
  @override
  String toString() {
    return CreatePostMalformedRowMapper.ensureInitialized().stringifyValue(
      this as CreatePostMalformedRow,
    );
  }
}

class CreatePostRateLimitedMapper
    extends ClassMapperBase<CreatePostRateLimited> {
  CreatePostRateLimitedMapper._();

  static CreatePostRateLimitedMapper? _instance;
  static CreatePostRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreatePostRateLimitedMapper._());
      CreatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostRateLimited';

  @override
  final MappableFields<CreatePostRateLimited> fields = const {};

  static CreatePostRateLimited _instantiate(DecodingData data) {
    return CreatePostRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostRateLimitedMappable {
  @override
  String toString() {
    return CreatePostRateLimitedMapper.ensureInitialized().stringifyValue(
      this as CreatePostRateLimited,
    );
  }
}

class CreatePostServerErrorMapper
    extends ClassMapperBase<CreatePostServerError> {
  CreatePostServerErrorMapper._();

  static CreatePostServerErrorMapper? _instance;
  static CreatePostServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreatePostServerErrorMapper._());
      CreatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostServerError';

  static int _$statusCode(CreatePostServerError v) => v.statusCode;
  static const Field<CreatePostServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<CreatePostServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static CreatePostServerError _instantiate(DecodingData data) {
    return CreatePostServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostServerErrorMappable {
  @override
  String toString() {
    return CreatePostServerErrorMapper.ensureInitialized().stringifyValue(
      this as CreatePostServerError,
    );
  }
}

class CreatePostUnexpectedMapper extends ClassMapperBase<CreatePostUnexpected> {
  CreatePostUnexpectedMapper._();

  static CreatePostUnexpectedMapper? _instance;
  static CreatePostUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreatePostUnexpectedMapper._());
      CreatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreatePostUnexpected';

  static Object _$error(CreatePostUnexpected v) => v.error;
  static const Field<CreatePostUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(CreatePostUnexpected v) => v.stackTrace;
  static const Field<CreatePostUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<CreatePostUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static CreatePostUnexpected _instantiate(DecodingData data) {
    return CreatePostUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreatePostUnexpectedMappable {
  @override
  String toString() {
    return CreatePostUnexpectedMapper.ensureInitialized().stringifyValue(
      this as CreatePostUnexpected,
    );
  }
}

