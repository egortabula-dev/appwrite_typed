// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'delete_lead_exception.dart';

class DeleteLeadExceptionMapper extends ClassMapperBase<DeleteLeadException> {
  DeleteLeadExceptionMapper._();

  static DeleteLeadExceptionMapper? _instance;
  static DeleteLeadExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteLeadExceptionMapper._());
      DeleteLeadNoConnectionMapper.ensureInitialized();
      DeleteLeadTimedOutMapper.ensureInitialized();
      DeleteLeadNotFoundMapper.ensureInitialized();
      DeleteLeadRestrictedMapper.ensureInitialized();
      DeleteLeadForbiddenMapper.ensureInitialized();
      DeleteLeadRateLimitedMapper.ensureInitialized();
      DeleteLeadServerErrorMapper.ensureInitialized();
      DeleteLeadUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteLeadException';

  @override
  final MappableFields<DeleteLeadException> fields = const {};

  static DeleteLeadException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('DeleteLeadException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteLeadExceptionMappable {}

class DeleteLeadNoConnectionMapper
    extends ClassMapperBase<DeleteLeadNoConnection> {
  DeleteLeadNoConnectionMapper._();

  static DeleteLeadNoConnectionMapper? _instance;
  static DeleteLeadNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteLeadNoConnectionMapper._());
      DeleteLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteLeadNoConnection';

  @override
  final MappableFields<DeleteLeadNoConnection> fields = const {};

  static DeleteLeadNoConnection _instantiate(DecodingData data) {
    return DeleteLeadNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteLeadNoConnectionMappable {
  @override
  String toString() {
    return DeleteLeadNoConnectionMapper.ensureInitialized().stringifyValue(
      this as DeleteLeadNoConnection,
    );
  }
}

class DeleteLeadTimedOutMapper extends ClassMapperBase<DeleteLeadTimedOut> {
  DeleteLeadTimedOutMapper._();

  static DeleteLeadTimedOutMapper? _instance;
  static DeleteLeadTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteLeadTimedOutMapper._());
      DeleteLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteLeadTimedOut';

  @override
  final MappableFields<DeleteLeadTimedOut> fields = const {};

  static DeleteLeadTimedOut _instantiate(DecodingData data) {
    return DeleteLeadTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteLeadTimedOutMappable {
  @override
  String toString() {
    return DeleteLeadTimedOutMapper.ensureInitialized().stringifyValue(
      this as DeleteLeadTimedOut,
    );
  }
}

class DeleteLeadNotFoundMapper extends ClassMapperBase<DeleteLeadNotFound> {
  DeleteLeadNotFoundMapper._();

  static DeleteLeadNotFoundMapper? _instance;
  static DeleteLeadNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteLeadNotFoundMapper._());
      DeleteLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteLeadNotFound';

  @override
  final MappableFields<DeleteLeadNotFound> fields = const {};

  static DeleteLeadNotFound _instantiate(DecodingData data) {
    return DeleteLeadNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteLeadNotFoundMappable {
  @override
  String toString() {
    return DeleteLeadNotFoundMapper.ensureInitialized().stringifyValue(
      this as DeleteLeadNotFound,
    );
  }
}

class DeleteLeadRestrictedMapper extends ClassMapperBase<DeleteLeadRestricted> {
  DeleteLeadRestrictedMapper._();

  static DeleteLeadRestrictedMapper? _instance;
  static DeleteLeadRestrictedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteLeadRestrictedMapper._());
      DeleteLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteLeadRestricted';

  @override
  final MappableFields<DeleteLeadRestricted> fields = const {};

  static DeleteLeadRestricted _instantiate(DecodingData data) {
    return DeleteLeadRestricted();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteLeadRestrictedMappable {
  @override
  String toString() {
    return DeleteLeadRestrictedMapper.ensureInitialized().stringifyValue(
      this as DeleteLeadRestricted,
    );
  }
}

class DeleteLeadForbiddenMapper extends ClassMapperBase<DeleteLeadForbidden> {
  DeleteLeadForbiddenMapper._();

  static DeleteLeadForbiddenMapper? _instance;
  static DeleteLeadForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteLeadForbiddenMapper._());
      DeleteLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteLeadForbidden';

  @override
  final MappableFields<DeleteLeadForbidden> fields = const {};

  static DeleteLeadForbidden _instantiate(DecodingData data) {
    return DeleteLeadForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteLeadForbiddenMappable {
  @override
  String toString() {
    return DeleteLeadForbiddenMapper.ensureInitialized().stringifyValue(
      this as DeleteLeadForbidden,
    );
  }
}

class DeleteLeadRateLimitedMapper
    extends ClassMapperBase<DeleteLeadRateLimited> {
  DeleteLeadRateLimitedMapper._();

  static DeleteLeadRateLimitedMapper? _instance;
  static DeleteLeadRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteLeadRateLimitedMapper._());
      DeleteLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteLeadRateLimited';

  @override
  final MappableFields<DeleteLeadRateLimited> fields = const {};

  static DeleteLeadRateLimited _instantiate(DecodingData data) {
    return DeleteLeadRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteLeadRateLimitedMappable {
  @override
  String toString() {
    return DeleteLeadRateLimitedMapper.ensureInitialized().stringifyValue(
      this as DeleteLeadRateLimited,
    );
  }
}

class DeleteLeadServerErrorMapper
    extends ClassMapperBase<DeleteLeadServerError> {
  DeleteLeadServerErrorMapper._();

  static DeleteLeadServerErrorMapper? _instance;
  static DeleteLeadServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteLeadServerErrorMapper._());
      DeleteLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteLeadServerError';

  static int _$statusCode(DeleteLeadServerError v) => v.statusCode;
  static const Field<DeleteLeadServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<DeleteLeadServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static DeleteLeadServerError _instantiate(DecodingData data) {
    return DeleteLeadServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteLeadServerErrorMappable {
  @override
  String toString() {
    return DeleteLeadServerErrorMapper.ensureInitialized().stringifyValue(
      this as DeleteLeadServerError,
    );
  }
}

class DeleteLeadUnexpectedMapper extends ClassMapperBase<DeleteLeadUnexpected> {
  DeleteLeadUnexpectedMapper._();

  static DeleteLeadUnexpectedMapper? _instance;
  static DeleteLeadUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteLeadUnexpectedMapper._());
      DeleteLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteLeadUnexpected';

  static Object _$error(DeleteLeadUnexpected v) => v.error;
  static const Field<DeleteLeadUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(DeleteLeadUnexpected v) => v.stackTrace;
  static const Field<DeleteLeadUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<DeleteLeadUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static DeleteLeadUnexpected _instantiate(DecodingData data) {
    return DeleteLeadUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteLeadUnexpectedMappable {
  @override
  String toString() {
    return DeleteLeadUnexpectedMapper.ensureInitialized().stringifyValue(
      this as DeleteLeadUnexpected,
    );
  }
}

