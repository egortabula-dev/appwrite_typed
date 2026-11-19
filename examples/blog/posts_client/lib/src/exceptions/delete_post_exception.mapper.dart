// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'delete_post_exception.dart';

class DeletePostExceptionMapper extends ClassMapperBase<DeletePostException> {
  DeletePostExceptionMapper._();

  static DeletePostExceptionMapper? _instance;
  static DeletePostExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeletePostExceptionMapper._());
      DeletePostNoConnectionMapper.ensureInitialized();
      DeletePostTimedOutMapper.ensureInitialized();
      DeletePostNotFoundMapper.ensureInitialized();
      DeletePostRestrictedMapper.ensureInitialized();
      DeletePostForbiddenMapper.ensureInitialized();
      DeletePostRateLimitedMapper.ensureInitialized();
      DeletePostServerErrorMapper.ensureInitialized();
      DeletePostUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeletePostException';

  @override
  final MappableFields<DeletePostException> fields = const {};

  static DeletePostException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('DeletePostException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeletePostExceptionMappable {}

class DeletePostNoConnectionMapper
    extends ClassMapperBase<DeletePostNoConnection> {
  DeletePostNoConnectionMapper._();

  static DeletePostNoConnectionMapper? _instance;
  static DeletePostNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeletePostNoConnectionMapper._());
      DeletePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeletePostNoConnection';

  @override
  final MappableFields<DeletePostNoConnection> fields = const {};

  static DeletePostNoConnection _instantiate(DecodingData data) {
    return DeletePostNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeletePostNoConnectionMappable {
  @override
  String toString() {
    return DeletePostNoConnectionMapper.ensureInitialized().stringifyValue(
      this as DeletePostNoConnection,
    );
  }
}

class DeletePostTimedOutMapper extends ClassMapperBase<DeletePostTimedOut> {
  DeletePostTimedOutMapper._();

  static DeletePostTimedOutMapper? _instance;
  static DeletePostTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeletePostTimedOutMapper._());
      DeletePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeletePostTimedOut';

  @override
  final MappableFields<DeletePostTimedOut> fields = const {};

  static DeletePostTimedOut _instantiate(DecodingData data) {
    return DeletePostTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeletePostTimedOutMappable {
  @override
  String toString() {
    return DeletePostTimedOutMapper.ensureInitialized().stringifyValue(
      this as DeletePostTimedOut,
    );
  }
}

class DeletePostNotFoundMapper extends ClassMapperBase<DeletePostNotFound> {
  DeletePostNotFoundMapper._();

  static DeletePostNotFoundMapper? _instance;
  static DeletePostNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeletePostNotFoundMapper._());
      DeletePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeletePostNotFound';

  @override
  final MappableFields<DeletePostNotFound> fields = const {};

  static DeletePostNotFound _instantiate(DecodingData data) {
    return DeletePostNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeletePostNotFoundMappable {
  @override
  String toString() {
    return DeletePostNotFoundMapper.ensureInitialized().stringifyValue(
      this as DeletePostNotFound,
    );
  }
}

class DeletePostRestrictedMapper extends ClassMapperBase<DeletePostRestricted> {
  DeletePostRestrictedMapper._();

  static DeletePostRestrictedMapper? _instance;
  static DeletePostRestrictedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeletePostRestrictedMapper._());
      DeletePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeletePostRestricted';

  @override
  final MappableFields<DeletePostRestricted> fields = const {};

  static DeletePostRestricted _instantiate(DecodingData data) {
    return DeletePostRestricted();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeletePostRestrictedMappable {
  @override
  String toString() {
    return DeletePostRestrictedMapper.ensureInitialized().stringifyValue(
      this as DeletePostRestricted,
    );
  }
}

class DeletePostForbiddenMapper extends ClassMapperBase<DeletePostForbidden> {
  DeletePostForbiddenMapper._();

  static DeletePostForbiddenMapper? _instance;
  static DeletePostForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeletePostForbiddenMapper._());
      DeletePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeletePostForbidden';

  @override
  final MappableFields<DeletePostForbidden> fields = const {};

  static DeletePostForbidden _instantiate(DecodingData data) {
    return DeletePostForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeletePostForbiddenMappable {
  @override
  String toString() {
    return DeletePostForbiddenMapper.ensureInitialized().stringifyValue(
      this as DeletePostForbidden,
    );
  }
}

class DeletePostRateLimitedMapper
    extends ClassMapperBase<DeletePostRateLimited> {
  DeletePostRateLimitedMapper._();

  static DeletePostRateLimitedMapper? _instance;
  static DeletePostRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeletePostRateLimitedMapper._());
      DeletePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeletePostRateLimited';

  @override
  final MappableFields<DeletePostRateLimited> fields = const {};

  static DeletePostRateLimited _instantiate(DecodingData data) {
    return DeletePostRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeletePostRateLimitedMappable {
  @override
  String toString() {
    return DeletePostRateLimitedMapper.ensureInitialized().stringifyValue(
      this as DeletePostRateLimited,
    );
  }
}

class DeletePostServerErrorMapper
    extends ClassMapperBase<DeletePostServerError> {
  DeletePostServerErrorMapper._();

  static DeletePostServerErrorMapper? _instance;
  static DeletePostServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeletePostServerErrorMapper._());
      DeletePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeletePostServerError';

  static int _$statusCode(DeletePostServerError v) => v.statusCode;
  static const Field<DeletePostServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<DeletePostServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static DeletePostServerError _instantiate(DecodingData data) {
    return DeletePostServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeletePostServerErrorMappable {
  @override
  String toString() {
    return DeletePostServerErrorMapper.ensureInitialized().stringifyValue(
      this as DeletePostServerError,
    );
  }
}

class DeletePostUnexpectedMapper extends ClassMapperBase<DeletePostUnexpected> {
  DeletePostUnexpectedMapper._();

  static DeletePostUnexpectedMapper? _instance;
  static DeletePostUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeletePostUnexpectedMapper._());
      DeletePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeletePostUnexpected';

  static Object _$error(DeletePostUnexpected v) => v.error;
  static const Field<DeletePostUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(DeletePostUnexpected v) => v.stackTrace;
  static const Field<DeletePostUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<DeletePostUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static DeletePostUnexpected _instantiate(DecodingData data) {
    return DeletePostUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeletePostUnexpectedMappable {
  @override
  String toString() {
    return DeletePostUnexpectedMapper.ensureInitialized().stringifyValue(
      this as DeletePostUnexpected,
    );
  }
}

