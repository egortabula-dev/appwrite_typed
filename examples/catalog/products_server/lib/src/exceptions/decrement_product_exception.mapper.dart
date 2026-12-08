// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'decrement_product_exception.dart';

class DecrementProductExceptionMapper
    extends ClassMapperBase<DecrementProductException> {
  DecrementProductExceptionMapper._();

  static DecrementProductExceptionMapper? _instance;
  static DecrementProductExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementProductExceptionMapper._(),
      );
      DecrementProductNoConnectionMapper.ensureInitialized();
      DecrementProductTimedOutMapper.ensureInitialized();
      DecrementProductNotFoundMapper.ensureInitialized();
      DecrementProductLimitReachedMapper.ensureInitialized();
      DecrementProductForbiddenMapper.ensureInitialized();
      DecrementProductRejectedMapper.ensureInitialized();
      DecrementProductMalformedRowMapper.ensureInitialized();
      DecrementProductRateLimitedMapper.ensureInitialized();
      DecrementProductServerErrorMapper.ensureInitialized();
      DecrementProductUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementProductException';

  @override
  final MappableFields<DecrementProductException> fields = const {};

  static DecrementProductException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('DecrementProductException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementProductExceptionMappable {}

class DecrementProductNoConnectionMapper
    extends ClassMapperBase<DecrementProductNoConnection> {
  DecrementProductNoConnectionMapper._();

  static DecrementProductNoConnectionMapper? _instance;
  static DecrementProductNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementProductNoConnectionMapper._(),
      );
      DecrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementProductNoConnection';

  @override
  final MappableFields<DecrementProductNoConnection> fields = const {};

  static DecrementProductNoConnection _instantiate(DecodingData data) {
    return DecrementProductNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementProductNoConnectionMappable {
  @override
  String toString() {
    return DecrementProductNoConnectionMapper.ensureInitialized()
        .stringifyValue(this as DecrementProductNoConnection);
  }
}

class DecrementProductTimedOutMapper
    extends ClassMapperBase<DecrementProductTimedOut> {
  DecrementProductTimedOutMapper._();

  static DecrementProductTimedOutMapper? _instance;
  static DecrementProductTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementProductTimedOutMapper._(),
      );
      DecrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementProductTimedOut';

  @override
  final MappableFields<DecrementProductTimedOut> fields = const {};

  static DecrementProductTimedOut _instantiate(DecodingData data) {
    return DecrementProductTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementProductTimedOutMappable {
  @override
  String toString() {
    return DecrementProductTimedOutMapper.ensureInitialized().stringifyValue(
      this as DecrementProductTimedOut,
    );
  }
}

class DecrementProductNotFoundMapper
    extends ClassMapperBase<DecrementProductNotFound> {
  DecrementProductNotFoundMapper._();

  static DecrementProductNotFoundMapper? _instance;
  static DecrementProductNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementProductNotFoundMapper._(),
      );
      DecrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementProductNotFound';

  @override
  final MappableFields<DecrementProductNotFound> fields = const {};

  static DecrementProductNotFound _instantiate(DecodingData data) {
    return DecrementProductNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementProductNotFoundMappable {
  @override
  String toString() {
    return DecrementProductNotFoundMapper.ensureInitialized().stringifyValue(
      this as DecrementProductNotFound,
    );
  }
}

class DecrementProductLimitReachedMapper
    extends ClassMapperBase<DecrementProductLimitReached> {
  DecrementProductLimitReachedMapper._();

  static DecrementProductLimitReachedMapper? _instance;
  static DecrementProductLimitReachedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementProductLimitReachedMapper._(),
      );
      DecrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementProductLimitReached';

  @override
  final MappableFields<DecrementProductLimitReached> fields = const {};

  static DecrementProductLimitReached _instantiate(DecodingData data) {
    return DecrementProductLimitReached();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementProductLimitReachedMappable {
  @override
  String toString() {
    return DecrementProductLimitReachedMapper.ensureInitialized()
        .stringifyValue(this as DecrementProductLimitReached);
  }
}

class DecrementProductForbiddenMapper
    extends ClassMapperBase<DecrementProductForbidden> {
  DecrementProductForbiddenMapper._();

  static DecrementProductForbiddenMapper? _instance;
  static DecrementProductForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementProductForbiddenMapper._(),
      );
      DecrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementProductForbidden';

  @override
  final MappableFields<DecrementProductForbidden> fields = const {};

  static DecrementProductForbidden _instantiate(DecodingData data) {
    return DecrementProductForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementProductForbiddenMappable {
  @override
  String toString() {
    return DecrementProductForbiddenMapper.ensureInitialized().stringifyValue(
      this as DecrementProductForbidden,
    );
  }
}

class DecrementProductRejectedMapper
    extends ClassMapperBase<DecrementProductRejected> {
  DecrementProductRejectedMapper._();

  static DecrementProductRejectedMapper? _instance;
  static DecrementProductRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementProductRejectedMapper._(),
      );
      DecrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementProductRejected';

  static Option<String> _$message(DecrementProductRejected v) => v.message;
  static const Field<DecrementProductRejected, Option<String>> _f$message =
      Field('message', _$message);

  @override
  final MappableFields<DecrementProductRejected> fields = const {
    #message: _f$message,
  };

  static DecrementProductRejected _instantiate(DecodingData data) {
    return DecrementProductRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementProductRejectedMappable {
  @override
  String toString() {
    return DecrementProductRejectedMapper.ensureInitialized().stringifyValue(
      this as DecrementProductRejected,
    );
  }
}

class DecrementProductMalformedRowMapper
    extends ClassMapperBase<DecrementProductMalformedRow> {
  DecrementProductMalformedRowMapper._();

  static DecrementProductMalformedRowMapper? _instance;
  static DecrementProductMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementProductMalformedRowMapper._(),
      );
      DecrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementProductMalformedRow';

  static MappingFailure _$failure(DecrementProductMalformedRow v) => v.failure;
  static const Field<DecrementProductMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<DecrementProductMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static DecrementProductMalformedRow _instantiate(DecodingData data) {
    return DecrementProductMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementProductMalformedRowMappable {
  @override
  String toString() {
    return DecrementProductMalformedRowMapper.ensureInitialized()
        .stringifyValue(this as DecrementProductMalformedRow);
  }
}

class DecrementProductRateLimitedMapper
    extends ClassMapperBase<DecrementProductRateLimited> {
  DecrementProductRateLimitedMapper._();

  static DecrementProductRateLimitedMapper? _instance;
  static DecrementProductRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementProductRateLimitedMapper._(),
      );
      DecrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementProductRateLimited';

  @override
  final MappableFields<DecrementProductRateLimited> fields = const {};

  static DecrementProductRateLimited _instantiate(DecodingData data) {
    return DecrementProductRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementProductRateLimitedMappable {
  @override
  String toString() {
    return DecrementProductRateLimitedMapper.ensureInitialized().stringifyValue(
      this as DecrementProductRateLimited,
    );
  }
}

class DecrementProductServerErrorMapper
    extends ClassMapperBase<DecrementProductServerError> {
  DecrementProductServerErrorMapper._();

  static DecrementProductServerErrorMapper? _instance;
  static DecrementProductServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementProductServerErrorMapper._(),
      );
      DecrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementProductServerError';

  static int _$statusCode(DecrementProductServerError v) => v.statusCode;
  static const Field<DecrementProductServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<DecrementProductServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static DecrementProductServerError _instantiate(DecodingData data) {
    return DecrementProductServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementProductServerErrorMappable {
  @override
  String toString() {
    return DecrementProductServerErrorMapper.ensureInitialized().stringifyValue(
      this as DecrementProductServerError,
    );
  }
}

class DecrementProductUnexpectedMapper
    extends ClassMapperBase<DecrementProductUnexpected> {
  DecrementProductUnexpectedMapper._();

  static DecrementProductUnexpectedMapper? _instance;
  static DecrementProductUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementProductUnexpectedMapper._(),
      );
      DecrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementProductUnexpected';

  static Object _$error(DecrementProductUnexpected v) => v.error;
  static const Field<DecrementProductUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(DecrementProductUnexpected v) => v.stackTrace;
  static const Field<DecrementProductUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<DecrementProductUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static DecrementProductUnexpected _instantiate(DecodingData data) {
    return DecrementProductUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementProductUnexpectedMappable {
  @override
  String toString() {
    return DecrementProductUnexpectedMapper.ensureInitialized().stringifyValue(
      this as DecrementProductUnexpected,
    );
  }
}

