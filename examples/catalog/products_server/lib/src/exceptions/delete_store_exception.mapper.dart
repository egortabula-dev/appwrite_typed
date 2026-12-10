// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'delete_store_exception.dart';

class DeleteStoreExceptionMapper extends ClassMapperBase<DeleteStoreException> {
  DeleteStoreExceptionMapper._();

  static DeleteStoreExceptionMapper? _instance;
  static DeleteStoreExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteStoreExceptionMapper._());
      DeleteStoreNoConnectionMapper.ensureInitialized();
      DeleteStoreTimedOutMapper.ensureInitialized();
      DeleteStoreNotFoundMapper.ensureInitialized();
      DeleteStoreRestrictedMapper.ensureInitialized();
      DeleteStoreForbiddenMapper.ensureInitialized();
      DeleteStoreRateLimitedMapper.ensureInitialized();
      DeleteStoreServerErrorMapper.ensureInitialized();
      DeleteStoreUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteStoreException';

  @override
  final MappableFields<DeleteStoreException> fields = const {};

  static DeleteStoreException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('DeleteStoreException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteStoreExceptionMappable {}

class DeleteStoreNoConnectionMapper
    extends ClassMapperBase<DeleteStoreNoConnection> {
  DeleteStoreNoConnectionMapper._();

  static DeleteStoreNoConnectionMapper? _instance;
  static DeleteStoreNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteStoreNoConnectionMapper._(),
      );
      DeleteStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteStoreNoConnection';

  @override
  final MappableFields<DeleteStoreNoConnection> fields = const {};

  static DeleteStoreNoConnection _instantiate(DecodingData data) {
    return DeleteStoreNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteStoreNoConnectionMappable {
  @override
  String toString() {
    return DeleteStoreNoConnectionMapper.ensureInitialized().stringifyValue(
      this as DeleteStoreNoConnection,
    );
  }
}

class DeleteStoreTimedOutMapper extends ClassMapperBase<DeleteStoreTimedOut> {
  DeleteStoreTimedOutMapper._();

  static DeleteStoreTimedOutMapper? _instance;
  static DeleteStoreTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteStoreTimedOutMapper._());
      DeleteStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteStoreTimedOut';

  @override
  final MappableFields<DeleteStoreTimedOut> fields = const {};

  static DeleteStoreTimedOut _instantiate(DecodingData data) {
    return DeleteStoreTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteStoreTimedOutMappable {
  @override
  String toString() {
    return DeleteStoreTimedOutMapper.ensureInitialized().stringifyValue(
      this as DeleteStoreTimedOut,
    );
  }
}

class DeleteStoreNotFoundMapper extends ClassMapperBase<DeleteStoreNotFound> {
  DeleteStoreNotFoundMapper._();

  static DeleteStoreNotFoundMapper? _instance;
  static DeleteStoreNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteStoreNotFoundMapper._());
      DeleteStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteStoreNotFound';

  @override
  final MappableFields<DeleteStoreNotFound> fields = const {};

  static DeleteStoreNotFound _instantiate(DecodingData data) {
    return DeleteStoreNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteStoreNotFoundMappable {
  @override
  String toString() {
    return DeleteStoreNotFoundMapper.ensureInitialized().stringifyValue(
      this as DeleteStoreNotFound,
    );
  }
}

class DeleteStoreRestrictedMapper
    extends ClassMapperBase<DeleteStoreRestricted> {
  DeleteStoreRestrictedMapper._();

  static DeleteStoreRestrictedMapper? _instance;
  static DeleteStoreRestrictedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteStoreRestrictedMapper._());
      DeleteStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteStoreRestricted';

  @override
  final MappableFields<DeleteStoreRestricted> fields = const {};

  static DeleteStoreRestricted _instantiate(DecodingData data) {
    return DeleteStoreRestricted();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteStoreRestrictedMappable {
  @override
  String toString() {
    return DeleteStoreRestrictedMapper.ensureInitialized().stringifyValue(
      this as DeleteStoreRestricted,
    );
  }
}

class DeleteStoreForbiddenMapper extends ClassMapperBase<DeleteStoreForbidden> {
  DeleteStoreForbiddenMapper._();

  static DeleteStoreForbiddenMapper? _instance;
  static DeleteStoreForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteStoreForbiddenMapper._());
      DeleteStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteStoreForbidden';

  @override
  final MappableFields<DeleteStoreForbidden> fields = const {};

  static DeleteStoreForbidden _instantiate(DecodingData data) {
    return DeleteStoreForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteStoreForbiddenMappable {
  @override
  String toString() {
    return DeleteStoreForbiddenMapper.ensureInitialized().stringifyValue(
      this as DeleteStoreForbidden,
    );
  }
}

class DeleteStoreRateLimitedMapper
    extends ClassMapperBase<DeleteStoreRateLimited> {
  DeleteStoreRateLimitedMapper._();

  static DeleteStoreRateLimitedMapper? _instance;
  static DeleteStoreRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteStoreRateLimitedMapper._());
      DeleteStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteStoreRateLimited';

  @override
  final MappableFields<DeleteStoreRateLimited> fields = const {};

  static DeleteStoreRateLimited _instantiate(DecodingData data) {
    return DeleteStoreRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteStoreRateLimitedMappable {
  @override
  String toString() {
    return DeleteStoreRateLimitedMapper.ensureInitialized().stringifyValue(
      this as DeleteStoreRateLimited,
    );
  }
}

class DeleteStoreServerErrorMapper
    extends ClassMapperBase<DeleteStoreServerError> {
  DeleteStoreServerErrorMapper._();

  static DeleteStoreServerErrorMapper? _instance;
  static DeleteStoreServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteStoreServerErrorMapper._());
      DeleteStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteStoreServerError';

  static int _$statusCode(DeleteStoreServerError v) => v.statusCode;
  static const Field<DeleteStoreServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<DeleteStoreServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static DeleteStoreServerError _instantiate(DecodingData data) {
    return DeleteStoreServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteStoreServerErrorMappable {
  @override
  String toString() {
    return DeleteStoreServerErrorMapper.ensureInitialized().stringifyValue(
      this as DeleteStoreServerError,
    );
  }
}

class DeleteStoreUnexpectedMapper
    extends ClassMapperBase<DeleteStoreUnexpected> {
  DeleteStoreUnexpectedMapper._();

  static DeleteStoreUnexpectedMapper? _instance;
  static DeleteStoreUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteStoreUnexpectedMapper._());
      DeleteStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteStoreUnexpected';

  static Object _$error(DeleteStoreUnexpected v) => v.error;
  static const Field<DeleteStoreUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(DeleteStoreUnexpected v) => v.stackTrace;
  static const Field<DeleteStoreUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<DeleteStoreUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static DeleteStoreUnexpected _instantiate(DecodingData data) {
    return DeleteStoreUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteStoreUnexpectedMappable {
  @override
  String toString() {
    return DeleteStoreUnexpectedMapper.ensureInitialized().stringifyValue(
      this as DeleteStoreUnexpected,
    );
  }
}

