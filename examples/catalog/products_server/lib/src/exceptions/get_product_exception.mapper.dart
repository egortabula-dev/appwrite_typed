// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_product_exception.dart';

class GetProductExceptionMapper extends ClassMapperBase<GetProductException> {
  GetProductExceptionMapper._();

  static GetProductExceptionMapper? _instance;
  static GetProductExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductExceptionMapper._());
      GetProductNoConnectionMapper.ensureInitialized();
      GetProductTimedOutMapper.ensureInitialized();
      GetProductNotFoundMapper.ensureInitialized();
      GetProductForbiddenMapper.ensureInitialized();
      GetProductMalformedRowMapper.ensureInitialized();
      GetProductRateLimitedMapper.ensureInitialized();
      GetProductServerErrorMapper.ensureInitialized();
      GetProductUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductException';

  @override
  final MappableFields<GetProductException> fields = const {};

  static GetProductException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetProductException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductExceptionMappable {}

class GetProductNoConnectionMapper
    extends ClassMapperBase<GetProductNoConnection> {
  GetProductNoConnectionMapper._();

  static GetProductNoConnectionMapper? _instance;
  static GetProductNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductNoConnectionMapper._());
      GetProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductNoConnection';

  @override
  final MappableFields<GetProductNoConnection> fields = const {};

  static GetProductNoConnection _instantiate(DecodingData data) {
    return GetProductNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductNoConnectionMappable {
  @override
  String toString() {
    return GetProductNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetProductNoConnection,
    );
  }
}

class GetProductTimedOutMapper extends ClassMapperBase<GetProductTimedOut> {
  GetProductTimedOutMapper._();

  static GetProductTimedOutMapper? _instance;
  static GetProductTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductTimedOutMapper._());
      GetProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductTimedOut';

  @override
  final MappableFields<GetProductTimedOut> fields = const {};

  static GetProductTimedOut _instantiate(DecodingData data) {
    return GetProductTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductTimedOutMappable {
  @override
  String toString() {
    return GetProductTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetProductTimedOut,
    );
  }
}

class GetProductNotFoundMapper extends ClassMapperBase<GetProductNotFound> {
  GetProductNotFoundMapper._();

  static GetProductNotFoundMapper? _instance;
  static GetProductNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductNotFoundMapper._());
      GetProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductNotFound';

  @override
  final MappableFields<GetProductNotFound> fields = const {};

  static GetProductNotFound _instantiate(DecodingData data) {
    return GetProductNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductNotFoundMappable {
  @override
  String toString() {
    return GetProductNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetProductNotFound,
    );
  }
}

class GetProductForbiddenMapper extends ClassMapperBase<GetProductForbidden> {
  GetProductForbiddenMapper._();

  static GetProductForbiddenMapper? _instance;
  static GetProductForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductForbiddenMapper._());
      GetProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductForbidden';

  @override
  final MappableFields<GetProductForbidden> fields = const {};

  static GetProductForbidden _instantiate(DecodingData data) {
    return GetProductForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductForbiddenMappable {
  @override
  String toString() {
    return GetProductForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetProductForbidden,
    );
  }
}

class GetProductMalformedRowMapper
    extends ClassMapperBase<GetProductMalformedRow> {
  GetProductMalformedRowMapper._();

  static GetProductMalformedRowMapper? _instance;
  static GetProductMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductMalformedRowMapper._());
      GetProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductMalformedRow';

  static MappingFailure _$failure(GetProductMalformedRow v) => v.failure;
  static const Field<GetProductMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<GetProductMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetProductMalformedRow _instantiate(DecodingData data) {
    return GetProductMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductMalformedRowMappable {
  @override
  String toString() {
    return GetProductMalformedRowMapper.ensureInitialized().stringifyValue(
      this as GetProductMalformedRow,
    );
  }
}

class GetProductRateLimitedMapper
    extends ClassMapperBase<GetProductRateLimited> {
  GetProductRateLimitedMapper._();

  static GetProductRateLimitedMapper? _instance;
  static GetProductRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductRateLimitedMapper._());
      GetProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductRateLimited';

  @override
  final MappableFields<GetProductRateLimited> fields = const {};

  static GetProductRateLimited _instantiate(DecodingData data) {
    return GetProductRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductRateLimitedMappable {
  @override
  String toString() {
    return GetProductRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetProductRateLimited,
    );
  }
}

class GetProductServerErrorMapper
    extends ClassMapperBase<GetProductServerError> {
  GetProductServerErrorMapper._();

  static GetProductServerErrorMapper? _instance;
  static GetProductServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductServerErrorMapper._());
      GetProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductServerError';

  static int _$statusCode(GetProductServerError v) => v.statusCode;
  static const Field<GetProductServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetProductServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetProductServerError _instantiate(DecodingData data) {
    return GetProductServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductServerErrorMappable {
  @override
  String toString() {
    return GetProductServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetProductServerError,
    );
  }
}

class GetProductUnexpectedMapper extends ClassMapperBase<GetProductUnexpected> {
  GetProductUnexpectedMapper._();

  static GetProductUnexpectedMapper? _instance;
  static GetProductUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductUnexpectedMapper._());
      GetProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductUnexpected';

  static Object _$error(GetProductUnexpected v) => v.error;
  static const Field<GetProductUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetProductUnexpected v) => v.stackTrace;
  static const Field<GetProductUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetProductUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetProductUnexpected _instantiate(DecodingData data) {
    return GetProductUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductUnexpectedMappable {
  @override
  String toString() {
    return GetProductUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetProductUnexpected,
    );
  }
}

