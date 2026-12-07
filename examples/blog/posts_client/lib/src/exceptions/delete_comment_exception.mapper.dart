// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'delete_comment_exception.dart';

class DeleteCommentExceptionMapper
    extends ClassMapperBase<DeleteCommentException> {
  DeleteCommentExceptionMapper._();

  static DeleteCommentExceptionMapper? _instance;
  static DeleteCommentExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteCommentExceptionMapper._());
      DeleteCommentNoConnectionMapper.ensureInitialized();
      DeleteCommentTimedOutMapper.ensureInitialized();
      DeleteCommentNotFoundMapper.ensureInitialized();
      DeleteCommentRestrictedMapper.ensureInitialized();
      DeleteCommentForbiddenMapper.ensureInitialized();
      DeleteCommentRateLimitedMapper.ensureInitialized();
      DeleteCommentServerErrorMapper.ensureInitialized();
      DeleteCommentUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteCommentException';

  @override
  final MappableFields<DeleteCommentException> fields = const {};

  static DeleteCommentException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('DeleteCommentException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteCommentExceptionMappable {}

class DeleteCommentNoConnectionMapper
    extends ClassMapperBase<DeleteCommentNoConnection> {
  DeleteCommentNoConnectionMapper._();

  static DeleteCommentNoConnectionMapper? _instance;
  static DeleteCommentNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteCommentNoConnectionMapper._(),
      );
      DeleteCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteCommentNoConnection';

  @override
  final MappableFields<DeleteCommentNoConnection> fields = const {};

  static DeleteCommentNoConnection _instantiate(DecodingData data) {
    return DeleteCommentNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteCommentNoConnectionMappable {
  @override
  String toString() {
    return DeleteCommentNoConnectionMapper.ensureInitialized().stringifyValue(
      this as DeleteCommentNoConnection,
    );
  }
}

class DeleteCommentTimedOutMapper
    extends ClassMapperBase<DeleteCommentTimedOut> {
  DeleteCommentTimedOutMapper._();

  static DeleteCommentTimedOutMapper? _instance;
  static DeleteCommentTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteCommentTimedOutMapper._());
      DeleteCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteCommentTimedOut';

  @override
  final MappableFields<DeleteCommentTimedOut> fields = const {};

  static DeleteCommentTimedOut _instantiate(DecodingData data) {
    return DeleteCommentTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteCommentTimedOutMappable {
  @override
  String toString() {
    return DeleteCommentTimedOutMapper.ensureInitialized().stringifyValue(
      this as DeleteCommentTimedOut,
    );
  }
}

class DeleteCommentNotFoundMapper
    extends ClassMapperBase<DeleteCommentNotFound> {
  DeleteCommentNotFoundMapper._();

  static DeleteCommentNotFoundMapper? _instance;
  static DeleteCommentNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteCommentNotFoundMapper._());
      DeleteCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteCommentNotFound';

  @override
  final MappableFields<DeleteCommentNotFound> fields = const {};

  static DeleteCommentNotFound _instantiate(DecodingData data) {
    return DeleteCommentNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteCommentNotFoundMappable {
  @override
  String toString() {
    return DeleteCommentNotFoundMapper.ensureInitialized().stringifyValue(
      this as DeleteCommentNotFound,
    );
  }
}

class DeleteCommentRestrictedMapper
    extends ClassMapperBase<DeleteCommentRestricted> {
  DeleteCommentRestrictedMapper._();

  static DeleteCommentRestrictedMapper? _instance;
  static DeleteCommentRestrictedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteCommentRestrictedMapper._(),
      );
      DeleteCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteCommentRestricted';

  @override
  final MappableFields<DeleteCommentRestricted> fields = const {};

  static DeleteCommentRestricted _instantiate(DecodingData data) {
    return DeleteCommentRestricted();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteCommentRestrictedMappable {
  @override
  String toString() {
    return DeleteCommentRestrictedMapper.ensureInitialized().stringifyValue(
      this as DeleteCommentRestricted,
    );
  }
}

class DeleteCommentForbiddenMapper
    extends ClassMapperBase<DeleteCommentForbidden> {
  DeleteCommentForbiddenMapper._();

  static DeleteCommentForbiddenMapper? _instance;
  static DeleteCommentForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteCommentForbiddenMapper._());
      DeleteCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteCommentForbidden';

  @override
  final MappableFields<DeleteCommentForbidden> fields = const {};

  static DeleteCommentForbidden _instantiate(DecodingData data) {
    return DeleteCommentForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteCommentForbiddenMappable {
  @override
  String toString() {
    return DeleteCommentForbiddenMapper.ensureInitialized().stringifyValue(
      this as DeleteCommentForbidden,
    );
  }
}

class DeleteCommentRateLimitedMapper
    extends ClassMapperBase<DeleteCommentRateLimited> {
  DeleteCommentRateLimitedMapper._();

  static DeleteCommentRateLimitedMapper? _instance;
  static DeleteCommentRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteCommentRateLimitedMapper._(),
      );
      DeleteCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteCommentRateLimited';

  @override
  final MappableFields<DeleteCommentRateLimited> fields = const {};

  static DeleteCommentRateLimited _instantiate(DecodingData data) {
    return DeleteCommentRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteCommentRateLimitedMappable {
  @override
  String toString() {
    return DeleteCommentRateLimitedMapper.ensureInitialized().stringifyValue(
      this as DeleteCommentRateLimited,
    );
  }
}

class DeleteCommentServerErrorMapper
    extends ClassMapperBase<DeleteCommentServerError> {
  DeleteCommentServerErrorMapper._();

  static DeleteCommentServerErrorMapper? _instance;
  static DeleteCommentServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteCommentServerErrorMapper._(),
      );
      DeleteCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteCommentServerError';

  static int _$statusCode(DeleteCommentServerError v) => v.statusCode;
  static const Field<DeleteCommentServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<DeleteCommentServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static DeleteCommentServerError _instantiate(DecodingData data) {
    return DeleteCommentServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteCommentServerErrorMappable {
  @override
  String toString() {
    return DeleteCommentServerErrorMapper.ensureInitialized().stringifyValue(
      this as DeleteCommentServerError,
    );
  }
}

class DeleteCommentUnexpectedMapper
    extends ClassMapperBase<DeleteCommentUnexpected> {
  DeleteCommentUnexpectedMapper._();

  static DeleteCommentUnexpectedMapper? _instance;
  static DeleteCommentUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteCommentUnexpectedMapper._(),
      );
      DeleteCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteCommentUnexpected';

  static Object _$error(DeleteCommentUnexpected v) => v.error;
  static const Field<DeleteCommentUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(DeleteCommentUnexpected v) => v.stackTrace;
  static const Field<DeleteCommentUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<DeleteCommentUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static DeleteCommentUnexpected _instantiate(DecodingData data) {
    return DeleteCommentUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteCommentUnexpectedMappable {
  @override
  String toString() {
    return DeleteCommentUnexpectedMapper.ensureInitialized().stringifyValue(
      this as DeleteCommentUnexpected,
    );
  }
}

