// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_report_views_exception.dart';

class GetReportViewsExceptionMapper
    extends ClassMapperBase<GetReportViewsException> {
  GetReportViewsExceptionMapper._();

  static GetReportViewsExceptionMapper? _instance;
  static GetReportViewsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetReportViewsExceptionMapper._(),
      );
      GetReportViewsNoConnectionMapper.ensureInitialized();
      GetReportViewsTimedOutMapper.ensureInitialized();
      GetReportViewsForbiddenMapper.ensureInitialized();
      GetReportViewsCursorNotFoundMapper.ensureInitialized();
      GetReportViewsRejectedMapper.ensureInitialized();
      GetReportViewsRateLimitedMapper.ensureInitialized();
      GetReportViewsServerErrorMapper.ensureInitialized();
      GetReportViewsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetReportViewsException';

  @override
  final MappableFields<GetReportViewsException> fields = const {};

  static GetReportViewsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetReportViewsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetReportViewsExceptionMappable {}

class GetReportViewsNoConnectionMapper
    extends ClassMapperBase<GetReportViewsNoConnection> {
  GetReportViewsNoConnectionMapper._();

  static GetReportViewsNoConnectionMapper? _instance;
  static GetReportViewsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetReportViewsNoConnectionMapper._(),
      );
      GetReportViewsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetReportViewsNoConnection';

  @override
  final MappableFields<GetReportViewsNoConnection> fields = const {};

  static GetReportViewsNoConnection _instantiate(DecodingData data) {
    return GetReportViewsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetReportViewsNoConnectionMappable {
  @override
  String toString() {
    return GetReportViewsNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetReportViewsNoConnection,
    );
  }
}

class GetReportViewsTimedOutMapper
    extends ClassMapperBase<GetReportViewsTimedOut> {
  GetReportViewsTimedOutMapper._();

  static GetReportViewsTimedOutMapper? _instance;
  static GetReportViewsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetReportViewsTimedOutMapper._());
      GetReportViewsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetReportViewsTimedOut';

  @override
  final MappableFields<GetReportViewsTimedOut> fields = const {};

  static GetReportViewsTimedOut _instantiate(DecodingData data) {
    return GetReportViewsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetReportViewsTimedOutMappable {
  @override
  String toString() {
    return GetReportViewsTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetReportViewsTimedOut,
    );
  }
}

class GetReportViewsForbiddenMapper
    extends ClassMapperBase<GetReportViewsForbidden> {
  GetReportViewsForbiddenMapper._();

  static GetReportViewsForbiddenMapper? _instance;
  static GetReportViewsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetReportViewsForbiddenMapper._(),
      );
      GetReportViewsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetReportViewsForbidden';

  @override
  final MappableFields<GetReportViewsForbidden> fields = const {};

  static GetReportViewsForbidden _instantiate(DecodingData data) {
    return GetReportViewsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetReportViewsForbiddenMappable {
  @override
  String toString() {
    return GetReportViewsForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetReportViewsForbidden,
    );
  }
}

class GetReportViewsCursorNotFoundMapper
    extends ClassMapperBase<GetReportViewsCursorNotFound> {
  GetReportViewsCursorNotFoundMapper._();

  static GetReportViewsCursorNotFoundMapper? _instance;
  static GetReportViewsCursorNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetReportViewsCursorNotFoundMapper._(),
      );
      GetReportViewsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetReportViewsCursorNotFound';

  @override
  final MappableFields<GetReportViewsCursorNotFound> fields = const {};

  static GetReportViewsCursorNotFound _instantiate(DecodingData data) {
    return GetReportViewsCursorNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetReportViewsCursorNotFoundMappable {
  @override
  String toString() {
    return GetReportViewsCursorNotFoundMapper.ensureInitialized()
        .stringifyValue(this as GetReportViewsCursorNotFound);
  }
}

class GetReportViewsRejectedMapper
    extends ClassMapperBase<GetReportViewsRejected> {
  GetReportViewsRejectedMapper._();

  static GetReportViewsRejectedMapper? _instance;
  static GetReportViewsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetReportViewsRejectedMapper._());
      GetReportViewsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetReportViewsRejected';

  static Option<String> _$message(GetReportViewsRejected v) => v.message;
  static const Field<GetReportViewsRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<GetReportViewsRejected> fields = const {
    #message: _f$message,
  };

  static GetReportViewsRejected _instantiate(DecodingData data) {
    return GetReportViewsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetReportViewsRejectedMappable {
  @override
  String toString() {
    return GetReportViewsRejectedMapper.ensureInitialized().stringifyValue(
      this as GetReportViewsRejected,
    );
  }
}

class GetReportViewsRateLimitedMapper
    extends ClassMapperBase<GetReportViewsRateLimited> {
  GetReportViewsRateLimitedMapper._();

  static GetReportViewsRateLimitedMapper? _instance;
  static GetReportViewsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetReportViewsRateLimitedMapper._(),
      );
      GetReportViewsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetReportViewsRateLimited';

  @override
  final MappableFields<GetReportViewsRateLimited> fields = const {};

  static GetReportViewsRateLimited _instantiate(DecodingData data) {
    return GetReportViewsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetReportViewsRateLimitedMappable {
  @override
  String toString() {
    return GetReportViewsRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetReportViewsRateLimited,
    );
  }
}

class GetReportViewsServerErrorMapper
    extends ClassMapperBase<GetReportViewsServerError> {
  GetReportViewsServerErrorMapper._();

  static GetReportViewsServerErrorMapper? _instance;
  static GetReportViewsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetReportViewsServerErrorMapper._(),
      );
      GetReportViewsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetReportViewsServerError';

  static int _$statusCode(GetReportViewsServerError v) => v.statusCode;
  static const Field<GetReportViewsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetReportViewsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetReportViewsServerError _instantiate(DecodingData data) {
    return GetReportViewsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetReportViewsServerErrorMappable {
  @override
  String toString() {
    return GetReportViewsServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetReportViewsServerError,
    );
  }
}

class GetReportViewsUnexpectedMapper
    extends ClassMapperBase<GetReportViewsUnexpected> {
  GetReportViewsUnexpectedMapper._();

  static GetReportViewsUnexpectedMapper? _instance;
  static GetReportViewsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetReportViewsUnexpectedMapper._(),
      );
      GetReportViewsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetReportViewsUnexpected';

  static Object _$error(GetReportViewsUnexpected v) => v.error;
  static const Field<GetReportViewsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetReportViewsUnexpected v) => v.stackTrace;
  static const Field<GetReportViewsUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<GetReportViewsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetReportViewsUnexpected _instantiate(DecodingData data) {
    return GetReportViewsUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetReportViewsUnexpectedMappable {
  @override
  String toString() {
    return GetReportViewsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetReportViewsUnexpected,
    );
  }
}

