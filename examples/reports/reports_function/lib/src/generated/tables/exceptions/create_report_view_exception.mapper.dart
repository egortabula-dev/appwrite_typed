// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'create_report_view_exception.dart';

class CreateReportViewExceptionMapper
    extends ClassMapperBase<CreateReportViewException> {
  CreateReportViewExceptionMapper._();

  static CreateReportViewExceptionMapper? _instance;
  static CreateReportViewExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateReportViewExceptionMapper._(),
      );
      CreateReportViewNoConnectionMapper.ensureInitialized();
      CreateReportViewTimedOutMapper.ensureInitialized();
      CreateReportViewUniqueViolationMapper.ensureInitialized();
      CreateReportViewAlreadyExistsMapper.ensureInitialized();
      CreateReportViewForbiddenMapper.ensureInitialized();
      CreateReportViewRejectedMapper.ensureInitialized();
      CreateReportViewMalformedRowMapper.ensureInitialized();
      CreateReportViewRateLimitedMapper.ensureInitialized();
      CreateReportViewServerErrorMapper.ensureInitialized();
      CreateReportViewUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateReportViewException';

  @override
  final MappableFields<CreateReportViewException> fields = const {};

  static CreateReportViewException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('CreateReportViewException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateReportViewExceptionMappable {}

class CreateReportViewNoConnectionMapper
    extends ClassMapperBase<CreateReportViewNoConnection> {
  CreateReportViewNoConnectionMapper._();

  static CreateReportViewNoConnectionMapper? _instance;
  static CreateReportViewNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateReportViewNoConnectionMapper._(),
      );
      CreateReportViewExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateReportViewNoConnection';

  @override
  final MappableFields<CreateReportViewNoConnection> fields = const {};

  static CreateReportViewNoConnection _instantiate(DecodingData data) {
    return CreateReportViewNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateReportViewNoConnectionMappable {
  @override
  String toString() {
    return CreateReportViewNoConnectionMapper.ensureInitialized()
        .stringifyValue(this as CreateReportViewNoConnection);
  }
}

class CreateReportViewTimedOutMapper
    extends ClassMapperBase<CreateReportViewTimedOut> {
  CreateReportViewTimedOutMapper._();

  static CreateReportViewTimedOutMapper? _instance;
  static CreateReportViewTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateReportViewTimedOutMapper._(),
      );
      CreateReportViewExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateReportViewTimedOut';

  @override
  final MappableFields<CreateReportViewTimedOut> fields = const {};

  static CreateReportViewTimedOut _instantiate(DecodingData data) {
    return CreateReportViewTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateReportViewTimedOutMappable {
  @override
  String toString() {
    return CreateReportViewTimedOutMapper.ensureInitialized().stringifyValue(
      this as CreateReportViewTimedOut,
    );
  }
}

class CreateReportViewUniqueViolationMapper
    extends ClassMapperBase<CreateReportViewUniqueViolation> {
  CreateReportViewUniqueViolationMapper._();

  static CreateReportViewUniqueViolationMapper? _instance;
  static CreateReportViewUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateReportViewUniqueViolationMapper._(),
      );
      CreateReportViewExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateReportViewUniqueViolation';

  @override
  final MappableFields<CreateReportViewUniqueViolation> fields = const {};

  static CreateReportViewUniqueViolation _instantiate(DecodingData data) {
    return CreateReportViewUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateReportViewUniqueViolationMappable {
  @override
  String toString() {
    return CreateReportViewUniqueViolationMapper.ensureInitialized()
        .stringifyValue(this as CreateReportViewUniqueViolation);
  }
}

class CreateReportViewAlreadyExistsMapper
    extends ClassMapperBase<CreateReportViewAlreadyExists> {
  CreateReportViewAlreadyExistsMapper._();

  static CreateReportViewAlreadyExistsMapper? _instance;
  static CreateReportViewAlreadyExistsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateReportViewAlreadyExistsMapper._(),
      );
      CreateReportViewExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateReportViewAlreadyExists';

  @override
  final MappableFields<CreateReportViewAlreadyExists> fields = const {};

  static CreateReportViewAlreadyExists _instantiate(DecodingData data) {
    return CreateReportViewAlreadyExists();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateReportViewAlreadyExistsMappable {
  @override
  String toString() {
    return CreateReportViewAlreadyExistsMapper.ensureInitialized()
        .stringifyValue(this as CreateReportViewAlreadyExists);
  }
}

class CreateReportViewForbiddenMapper
    extends ClassMapperBase<CreateReportViewForbidden> {
  CreateReportViewForbiddenMapper._();

  static CreateReportViewForbiddenMapper? _instance;
  static CreateReportViewForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateReportViewForbiddenMapper._(),
      );
      CreateReportViewExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateReportViewForbidden';

  @override
  final MappableFields<CreateReportViewForbidden> fields = const {};

  static CreateReportViewForbidden _instantiate(DecodingData data) {
    return CreateReportViewForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateReportViewForbiddenMappable {
  @override
  String toString() {
    return CreateReportViewForbiddenMapper.ensureInitialized().stringifyValue(
      this as CreateReportViewForbidden,
    );
  }
}

class CreateReportViewRejectedMapper
    extends ClassMapperBase<CreateReportViewRejected> {
  CreateReportViewRejectedMapper._();

  static CreateReportViewRejectedMapper? _instance;
  static CreateReportViewRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateReportViewRejectedMapper._(),
      );
      CreateReportViewExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateReportViewRejected';

  static Option<String> _$message(CreateReportViewRejected v) => v.message;
  static const Field<CreateReportViewRejected, Option<String>> _f$message =
      Field('message', _$message);

  @override
  final MappableFields<CreateReportViewRejected> fields = const {
    #message: _f$message,
  };

  static CreateReportViewRejected _instantiate(DecodingData data) {
    return CreateReportViewRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateReportViewRejectedMappable {
  @override
  String toString() {
    return CreateReportViewRejectedMapper.ensureInitialized().stringifyValue(
      this as CreateReportViewRejected,
    );
  }
}

class CreateReportViewMalformedRowMapper
    extends ClassMapperBase<CreateReportViewMalformedRow> {
  CreateReportViewMalformedRowMapper._();

  static CreateReportViewMalformedRowMapper? _instance;
  static CreateReportViewMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateReportViewMalformedRowMapper._(),
      );
      CreateReportViewExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateReportViewMalformedRow';

  static MappingFailure _$failure(CreateReportViewMalformedRow v) => v.failure;
  static const Field<CreateReportViewMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<CreateReportViewMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static CreateReportViewMalformedRow _instantiate(DecodingData data) {
    return CreateReportViewMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateReportViewMalformedRowMappable {
  @override
  String toString() {
    return CreateReportViewMalformedRowMapper.ensureInitialized()
        .stringifyValue(this as CreateReportViewMalformedRow);
  }
}

class CreateReportViewRateLimitedMapper
    extends ClassMapperBase<CreateReportViewRateLimited> {
  CreateReportViewRateLimitedMapper._();

  static CreateReportViewRateLimitedMapper? _instance;
  static CreateReportViewRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateReportViewRateLimitedMapper._(),
      );
      CreateReportViewExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateReportViewRateLimited';

  @override
  final MappableFields<CreateReportViewRateLimited> fields = const {};

  static CreateReportViewRateLimited _instantiate(DecodingData data) {
    return CreateReportViewRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateReportViewRateLimitedMappable {
  @override
  String toString() {
    return CreateReportViewRateLimitedMapper.ensureInitialized().stringifyValue(
      this as CreateReportViewRateLimited,
    );
  }
}

class CreateReportViewServerErrorMapper
    extends ClassMapperBase<CreateReportViewServerError> {
  CreateReportViewServerErrorMapper._();

  static CreateReportViewServerErrorMapper? _instance;
  static CreateReportViewServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateReportViewServerErrorMapper._(),
      );
      CreateReportViewExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateReportViewServerError';

  static int _$statusCode(CreateReportViewServerError v) => v.statusCode;
  static const Field<CreateReportViewServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<CreateReportViewServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static CreateReportViewServerError _instantiate(DecodingData data) {
    return CreateReportViewServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateReportViewServerErrorMappable {
  @override
  String toString() {
    return CreateReportViewServerErrorMapper.ensureInitialized().stringifyValue(
      this as CreateReportViewServerError,
    );
  }
}

class CreateReportViewUnexpectedMapper
    extends ClassMapperBase<CreateReportViewUnexpected> {
  CreateReportViewUnexpectedMapper._();

  static CreateReportViewUnexpectedMapper? _instance;
  static CreateReportViewUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateReportViewUnexpectedMapper._(),
      );
      CreateReportViewExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateReportViewUnexpected';

  static Object _$error(CreateReportViewUnexpected v) => v.error;
  static const Field<CreateReportViewUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(CreateReportViewUnexpected v) => v.stackTrace;
  static const Field<CreateReportViewUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<CreateReportViewUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static CreateReportViewUnexpected _instantiate(DecodingData data) {
    return CreateReportViewUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateReportViewUnexpectedMappable {
  @override
  String toString() {
    return CreateReportViewUnexpectedMapper.ensureInitialized().stringifyValue(
      this as CreateReportViewUnexpected,
    );
  }
}

