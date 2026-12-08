// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'delete_products_exception.dart';

class DeleteProductsExceptionMapper
    extends ClassMapperBase<DeleteProductsException> {
  DeleteProductsExceptionMapper._();

  static DeleteProductsExceptionMapper? _instance;
  static DeleteProductsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductsExceptionMapper._(),
      );
      DeleteProductsNoConnectionMapper.ensureInitialized();
      DeleteProductsTimedOutMapper.ensureInitialized();
      DeleteProductsRestrictedMapper.ensureInitialized();
      DeleteProductsForbiddenMapper.ensureInitialized();
      DeleteProductsRejectedMapper.ensureInitialized();
      DeleteProductsRateLimitedMapper.ensureInitialized();
      DeleteProductsServerErrorMapper.ensureInitialized();
      DeleteProductsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductsException';

  @override
  final MappableFields<DeleteProductsException> fields = const {};

  static DeleteProductsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('DeleteProductsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductsExceptionMappable {}

class DeleteProductsNoConnectionMapper
    extends ClassMapperBase<DeleteProductsNoConnection> {
  DeleteProductsNoConnectionMapper._();

  static DeleteProductsNoConnectionMapper? _instance;
  static DeleteProductsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductsNoConnectionMapper._(),
      );
      DeleteProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductsNoConnection';

  @override
  final MappableFields<DeleteProductsNoConnection> fields = const {};

  static DeleteProductsNoConnection _instantiate(DecodingData data) {
    return DeleteProductsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductsNoConnectionMappable {
  @override
  String toString() {
    return DeleteProductsNoConnectionMapper.ensureInitialized().stringifyValue(
      this as DeleteProductsNoConnection,
    );
  }
}

class DeleteProductsTimedOutMapper
    extends ClassMapperBase<DeleteProductsTimedOut> {
  DeleteProductsTimedOutMapper._();

  static DeleteProductsTimedOutMapper? _instance;
  static DeleteProductsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteProductsTimedOutMapper._());
      DeleteProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductsTimedOut';

  @override
  final MappableFields<DeleteProductsTimedOut> fields = const {};

  static DeleteProductsTimedOut _instantiate(DecodingData data) {
    return DeleteProductsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductsTimedOutMappable {
  @override
  String toString() {
    return DeleteProductsTimedOutMapper.ensureInitialized().stringifyValue(
      this as DeleteProductsTimedOut,
    );
  }
}

class DeleteProductsRestrictedMapper
    extends ClassMapperBase<DeleteProductsRestricted> {
  DeleteProductsRestrictedMapper._();

  static DeleteProductsRestrictedMapper? _instance;
  static DeleteProductsRestrictedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductsRestrictedMapper._(),
      );
      DeleteProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductsRestricted';

  @override
  final MappableFields<DeleteProductsRestricted> fields = const {};

  static DeleteProductsRestricted _instantiate(DecodingData data) {
    return DeleteProductsRestricted();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductsRestrictedMappable {
  @override
  String toString() {
    return DeleteProductsRestrictedMapper.ensureInitialized().stringifyValue(
      this as DeleteProductsRestricted,
    );
  }
}

class DeleteProductsForbiddenMapper
    extends ClassMapperBase<DeleteProductsForbidden> {
  DeleteProductsForbiddenMapper._();

  static DeleteProductsForbiddenMapper? _instance;
  static DeleteProductsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductsForbiddenMapper._(),
      );
      DeleteProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductsForbidden';

  @override
  final MappableFields<DeleteProductsForbidden> fields = const {};

  static DeleteProductsForbidden _instantiate(DecodingData data) {
    return DeleteProductsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductsForbiddenMappable {
  @override
  String toString() {
    return DeleteProductsForbiddenMapper.ensureInitialized().stringifyValue(
      this as DeleteProductsForbidden,
    );
  }
}

class DeleteProductsRejectedMapper
    extends ClassMapperBase<DeleteProductsRejected> {
  DeleteProductsRejectedMapper._();

  static DeleteProductsRejectedMapper? _instance;
  static DeleteProductsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteProductsRejectedMapper._());
      DeleteProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductsRejected';

  static Option<String> _$message(DeleteProductsRejected v) => v.message;
  static const Field<DeleteProductsRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<DeleteProductsRejected> fields = const {
    #message: _f$message,
  };

  static DeleteProductsRejected _instantiate(DecodingData data) {
    return DeleteProductsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductsRejectedMappable {
  @override
  String toString() {
    return DeleteProductsRejectedMapper.ensureInitialized().stringifyValue(
      this as DeleteProductsRejected,
    );
  }
}

class DeleteProductsRateLimitedMapper
    extends ClassMapperBase<DeleteProductsRateLimited> {
  DeleteProductsRateLimitedMapper._();

  static DeleteProductsRateLimitedMapper? _instance;
  static DeleteProductsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductsRateLimitedMapper._(),
      );
      DeleteProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductsRateLimited';

  @override
  final MappableFields<DeleteProductsRateLimited> fields = const {};

  static DeleteProductsRateLimited _instantiate(DecodingData data) {
    return DeleteProductsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductsRateLimitedMappable {
  @override
  String toString() {
    return DeleteProductsRateLimitedMapper.ensureInitialized().stringifyValue(
      this as DeleteProductsRateLimited,
    );
  }
}

class DeleteProductsServerErrorMapper
    extends ClassMapperBase<DeleteProductsServerError> {
  DeleteProductsServerErrorMapper._();

  static DeleteProductsServerErrorMapper? _instance;
  static DeleteProductsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductsServerErrorMapper._(),
      );
      DeleteProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductsServerError';

  static int _$statusCode(DeleteProductsServerError v) => v.statusCode;
  static const Field<DeleteProductsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<DeleteProductsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static DeleteProductsServerError _instantiate(DecodingData data) {
    return DeleteProductsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductsServerErrorMappable {
  @override
  String toString() {
    return DeleteProductsServerErrorMapper.ensureInitialized().stringifyValue(
      this as DeleteProductsServerError,
    );
  }
}

class DeleteProductsUnexpectedMapper
    extends ClassMapperBase<DeleteProductsUnexpected> {
  DeleteProductsUnexpectedMapper._();

  static DeleteProductsUnexpectedMapper? _instance;
  static DeleteProductsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductsUnexpectedMapper._(),
      );
      DeleteProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductsUnexpected';

  static Object _$error(DeleteProductsUnexpected v) => v.error;
  static const Field<DeleteProductsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(DeleteProductsUnexpected v) => v.stackTrace;
  static const Field<DeleteProductsUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<DeleteProductsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static DeleteProductsUnexpected _instantiate(DecodingData data) {
    return DeleteProductsUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductsUnexpectedMappable {
  @override
  String toString() {
    return DeleteProductsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as DeleteProductsUnexpected,
    );
  }
}

