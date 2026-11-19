// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'create_lead_exception.dart';

class CreateLeadExceptionMapper extends ClassMapperBase<CreateLeadException> {
  CreateLeadExceptionMapper._();

  static CreateLeadExceptionMapper? _instance;
  static CreateLeadExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateLeadExceptionMapper._());
      CreateLeadNoConnectionMapper.ensureInitialized();
      CreateLeadTimedOutMapper.ensureInitialized();
      CreateLeadUniqueViolationMapper.ensureInitialized();
      CreateLeadAlreadyExistsMapper.ensureInitialized();
      CreateLeadForbiddenMapper.ensureInitialized();
      CreateLeadRejectedMapper.ensureInitialized();
      CreateLeadMalformedRowMapper.ensureInitialized();
      CreateLeadRateLimitedMapper.ensureInitialized();
      CreateLeadServerErrorMapper.ensureInitialized();
      CreateLeadUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateLeadException';

  @override
  final MappableFields<CreateLeadException> fields = const {};

  static CreateLeadException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('CreateLeadException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateLeadExceptionMappable {}

class CreateLeadNoConnectionMapper
    extends ClassMapperBase<CreateLeadNoConnection> {
  CreateLeadNoConnectionMapper._();

  static CreateLeadNoConnectionMapper? _instance;
  static CreateLeadNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateLeadNoConnectionMapper._());
      CreateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateLeadNoConnection';

  @override
  final MappableFields<CreateLeadNoConnection> fields = const {};

  static CreateLeadNoConnection _instantiate(DecodingData data) {
    return CreateLeadNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateLeadNoConnectionMappable {
  @override
  String toString() {
    return CreateLeadNoConnectionMapper.ensureInitialized().stringifyValue(
      this as CreateLeadNoConnection,
    );
  }
}

class CreateLeadTimedOutMapper extends ClassMapperBase<CreateLeadTimedOut> {
  CreateLeadTimedOutMapper._();

  static CreateLeadTimedOutMapper? _instance;
  static CreateLeadTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateLeadTimedOutMapper._());
      CreateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateLeadTimedOut';

  @override
  final MappableFields<CreateLeadTimedOut> fields = const {};

  static CreateLeadTimedOut _instantiate(DecodingData data) {
    return CreateLeadTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateLeadTimedOutMappable {
  @override
  String toString() {
    return CreateLeadTimedOutMapper.ensureInitialized().stringifyValue(
      this as CreateLeadTimedOut,
    );
  }
}

class CreateLeadUniqueViolationMapper
    extends ClassMapperBase<CreateLeadUniqueViolation> {
  CreateLeadUniqueViolationMapper._();

  static CreateLeadUniqueViolationMapper? _instance;
  static CreateLeadUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateLeadUniqueViolationMapper._(),
      );
      CreateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateLeadUniqueViolation';

  @override
  final MappableFields<CreateLeadUniqueViolation> fields = const {};

  static CreateLeadUniqueViolation _instantiate(DecodingData data) {
    return CreateLeadUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateLeadUniqueViolationMappable {
  @override
  String toString() {
    return CreateLeadUniqueViolationMapper.ensureInitialized().stringifyValue(
      this as CreateLeadUniqueViolation,
    );
  }
}

class CreateLeadAlreadyExistsMapper
    extends ClassMapperBase<CreateLeadAlreadyExists> {
  CreateLeadAlreadyExistsMapper._();

  static CreateLeadAlreadyExistsMapper? _instance;
  static CreateLeadAlreadyExistsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateLeadAlreadyExistsMapper._(),
      );
      CreateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateLeadAlreadyExists';

  @override
  final MappableFields<CreateLeadAlreadyExists> fields = const {};

  static CreateLeadAlreadyExists _instantiate(DecodingData data) {
    return CreateLeadAlreadyExists();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateLeadAlreadyExistsMappable {
  @override
  String toString() {
    return CreateLeadAlreadyExistsMapper.ensureInitialized().stringifyValue(
      this as CreateLeadAlreadyExists,
    );
  }
}

class CreateLeadForbiddenMapper extends ClassMapperBase<CreateLeadForbidden> {
  CreateLeadForbiddenMapper._();

  static CreateLeadForbiddenMapper? _instance;
  static CreateLeadForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateLeadForbiddenMapper._());
      CreateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateLeadForbidden';

  @override
  final MappableFields<CreateLeadForbidden> fields = const {};

  static CreateLeadForbidden _instantiate(DecodingData data) {
    return CreateLeadForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateLeadForbiddenMappable {
  @override
  String toString() {
    return CreateLeadForbiddenMapper.ensureInitialized().stringifyValue(
      this as CreateLeadForbidden,
    );
  }
}

class CreateLeadRejectedMapper extends ClassMapperBase<CreateLeadRejected> {
  CreateLeadRejectedMapper._();

  static CreateLeadRejectedMapper? _instance;
  static CreateLeadRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateLeadRejectedMapper._());
      CreateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateLeadRejected';

  static Option<String> _$message(CreateLeadRejected v) => v.message;
  static const Field<CreateLeadRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<CreateLeadRejected> fields = const {
    #message: _f$message,
  };

  static CreateLeadRejected _instantiate(DecodingData data) {
    return CreateLeadRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateLeadRejectedMappable {
  @override
  String toString() {
    return CreateLeadRejectedMapper.ensureInitialized().stringifyValue(
      this as CreateLeadRejected,
    );
  }
}

class CreateLeadMalformedRowMapper
    extends ClassMapperBase<CreateLeadMalformedRow> {
  CreateLeadMalformedRowMapper._();

  static CreateLeadMalformedRowMapper? _instance;
  static CreateLeadMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateLeadMalformedRowMapper._());
      CreateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateLeadMalformedRow';

  static MappingFailure _$failure(CreateLeadMalformedRow v) => v.failure;
  static const Field<CreateLeadMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<CreateLeadMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static CreateLeadMalformedRow _instantiate(DecodingData data) {
    return CreateLeadMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateLeadMalformedRowMappable {
  @override
  String toString() {
    return CreateLeadMalformedRowMapper.ensureInitialized().stringifyValue(
      this as CreateLeadMalformedRow,
    );
  }
}

class CreateLeadRateLimitedMapper
    extends ClassMapperBase<CreateLeadRateLimited> {
  CreateLeadRateLimitedMapper._();

  static CreateLeadRateLimitedMapper? _instance;
  static CreateLeadRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateLeadRateLimitedMapper._());
      CreateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateLeadRateLimited';

  @override
  final MappableFields<CreateLeadRateLimited> fields = const {};

  static CreateLeadRateLimited _instantiate(DecodingData data) {
    return CreateLeadRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateLeadRateLimitedMappable {
  @override
  String toString() {
    return CreateLeadRateLimitedMapper.ensureInitialized().stringifyValue(
      this as CreateLeadRateLimited,
    );
  }
}

class CreateLeadServerErrorMapper
    extends ClassMapperBase<CreateLeadServerError> {
  CreateLeadServerErrorMapper._();

  static CreateLeadServerErrorMapper? _instance;
  static CreateLeadServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateLeadServerErrorMapper._());
      CreateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateLeadServerError';

  static int _$statusCode(CreateLeadServerError v) => v.statusCode;
  static const Field<CreateLeadServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<CreateLeadServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static CreateLeadServerError _instantiate(DecodingData data) {
    return CreateLeadServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateLeadServerErrorMappable {
  @override
  String toString() {
    return CreateLeadServerErrorMapper.ensureInitialized().stringifyValue(
      this as CreateLeadServerError,
    );
  }
}

class CreateLeadUnexpectedMapper extends ClassMapperBase<CreateLeadUnexpected> {
  CreateLeadUnexpectedMapper._();

  static CreateLeadUnexpectedMapper? _instance;
  static CreateLeadUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateLeadUnexpectedMapper._());
      CreateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateLeadUnexpected';

  static Object _$error(CreateLeadUnexpected v) => v.error;
  static const Field<CreateLeadUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(CreateLeadUnexpected v) => v.stackTrace;
  static const Field<CreateLeadUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<CreateLeadUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static CreateLeadUnexpected _instantiate(DecodingData data) {
    return CreateLeadUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateLeadUnexpectedMappable {
  @override
  String toString() {
    return CreateLeadUnexpectedMapper.ensureInitialized().stringifyValue(
      this as CreateLeadUnexpected,
    );
  }
}

