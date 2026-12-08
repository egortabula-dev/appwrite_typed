// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_products_exception.dart';

class GetProductsExceptionMapper extends ClassMapperBase<GetProductsException> {
  GetProductsExceptionMapper._();

  static GetProductsExceptionMapper? _instance;
  static GetProductsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductsExceptionMapper._());
      GetProductsNoConnectionMapper.ensureInitialized();
      GetProductsTimedOutMapper.ensureInitialized();
      GetProductsForbiddenMapper.ensureInitialized();
      GetProductsCursorNotFoundMapper.ensureInitialized();
      GetProductsRejectedMapper.ensureInitialized();
      GetProductsMalformedRowMapper.ensureInitialized();
      GetProductsRateLimitedMapper.ensureInitialized();
      GetProductsServerErrorMapper.ensureInitialized();
      GetProductsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductsException';

  @override
  final MappableFields<GetProductsException> fields = const {};

  static GetProductsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetProductsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductsExceptionMappable {}

class GetProductsNoConnectionMapper
    extends ClassMapperBase<GetProductsNoConnection> {
  GetProductsNoConnectionMapper._();

  static GetProductsNoConnectionMapper? _instance;
  static GetProductsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetProductsNoConnectionMapper._(),
      );
      GetProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductsNoConnection';

  @override
  final MappableFields<GetProductsNoConnection> fields = const {};

  static GetProductsNoConnection _instantiate(DecodingData data) {
    return GetProductsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductsNoConnectionMappable {
  @override
  String toString() {
    return GetProductsNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetProductsNoConnection,
    );
  }
}

class GetProductsTimedOutMapper extends ClassMapperBase<GetProductsTimedOut> {
  GetProductsTimedOutMapper._();

  static GetProductsTimedOutMapper? _instance;
  static GetProductsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductsTimedOutMapper._());
      GetProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductsTimedOut';

  @override
  final MappableFields<GetProductsTimedOut> fields = const {};

  static GetProductsTimedOut _instantiate(DecodingData data) {
    return GetProductsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductsTimedOutMappable {
  @override
  String toString() {
    return GetProductsTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetProductsTimedOut,
    );
  }
}

class GetProductsForbiddenMapper extends ClassMapperBase<GetProductsForbidden> {
  GetProductsForbiddenMapper._();

  static GetProductsForbiddenMapper? _instance;
  static GetProductsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductsForbiddenMapper._());
      GetProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductsForbidden';

  @override
  final MappableFields<GetProductsForbidden> fields = const {};

  static GetProductsForbidden _instantiate(DecodingData data) {
    return GetProductsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductsForbiddenMappable {
  @override
  String toString() {
    return GetProductsForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetProductsForbidden,
    );
  }
}

class GetProductsCursorNotFoundMapper
    extends ClassMapperBase<GetProductsCursorNotFound> {
  GetProductsCursorNotFoundMapper._();

  static GetProductsCursorNotFoundMapper? _instance;
  static GetProductsCursorNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetProductsCursorNotFoundMapper._(),
      );
      GetProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductsCursorNotFound';

  @override
  final MappableFields<GetProductsCursorNotFound> fields = const {};

  static GetProductsCursorNotFound _instantiate(DecodingData data) {
    return GetProductsCursorNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductsCursorNotFoundMappable {
  @override
  String toString() {
    return GetProductsCursorNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetProductsCursorNotFound,
    );
  }
}

class GetProductsRejectedMapper extends ClassMapperBase<GetProductsRejected> {
  GetProductsRejectedMapper._();

  static GetProductsRejectedMapper? _instance;
  static GetProductsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductsRejectedMapper._());
      GetProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductsRejected';

  static Option<String> _$message(GetProductsRejected v) => v.message;
  static const Field<GetProductsRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<GetProductsRejected> fields = const {
    #message: _f$message,
  };

  static GetProductsRejected _instantiate(DecodingData data) {
    return GetProductsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductsRejectedMappable {
  @override
  String toString() {
    return GetProductsRejectedMapper.ensureInitialized().stringifyValue(
      this as GetProductsRejected,
    );
  }
}

class GetProductsMalformedRowMapper
    extends ClassMapperBase<GetProductsMalformedRow> {
  GetProductsMalformedRowMapper._();

  static GetProductsMalformedRowMapper? _instance;
  static GetProductsMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetProductsMalformedRowMapper._(),
      );
      GetProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductsMalformedRow';

  static MappingFailure _$failure(GetProductsMalformedRow v) => v.failure;
  static const Field<GetProductsMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<GetProductsMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetProductsMalformedRow _instantiate(DecodingData data) {
    return GetProductsMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductsMalformedRowMappable {
  @override
  String toString() {
    return GetProductsMalformedRowMapper.ensureInitialized().stringifyValue(
      this as GetProductsMalformedRow,
    );
  }
}

class GetProductsRateLimitedMapper
    extends ClassMapperBase<GetProductsRateLimited> {
  GetProductsRateLimitedMapper._();

  static GetProductsRateLimitedMapper? _instance;
  static GetProductsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductsRateLimitedMapper._());
      GetProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductsRateLimited';

  @override
  final MappableFields<GetProductsRateLimited> fields = const {};

  static GetProductsRateLimited _instantiate(DecodingData data) {
    return GetProductsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductsRateLimitedMappable {
  @override
  String toString() {
    return GetProductsRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetProductsRateLimited,
    );
  }
}

class GetProductsServerErrorMapper
    extends ClassMapperBase<GetProductsServerError> {
  GetProductsServerErrorMapper._();

  static GetProductsServerErrorMapper? _instance;
  static GetProductsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductsServerErrorMapper._());
      GetProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductsServerError';

  static int _$statusCode(GetProductsServerError v) => v.statusCode;
  static const Field<GetProductsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetProductsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetProductsServerError _instantiate(DecodingData data) {
    return GetProductsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductsServerErrorMappable {
  @override
  String toString() {
    return GetProductsServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetProductsServerError,
    );
  }
}

class GetProductsUnexpectedMapper
    extends ClassMapperBase<GetProductsUnexpected> {
  GetProductsUnexpectedMapper._();

  static GetProductsUnexpectedMapper? _instance;
  static GetProductsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetProductsUnexpectedMapper._());
      GetProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductsUnexpected';

  static Object _$error(GetProductsUnexpected v) => v.error;
  static const Field<GetProductsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetProductsUnexpected v) => v.stackTrace;
  static const Field<GetProductsUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetProductsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetProductsUnexpected _instantiate(DecodingData data) {
    return GetProductsUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductsUnexpectedMappable {
  @override
  String toString() {
    return GetProductsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetProductsUnexpected,
    );
  }
}

