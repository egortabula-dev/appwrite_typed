// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_leads_exception.dart';

class GetLeadsExceptionMapper extends ClassMapperBase<GetLeadsException> {
  GetLeadsExceptionMapper._();

  static GetLeadsExceptionMapper? _instance;
  static GetLeadsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadsExceptionMapper._());
      GetLeadsNoConnectionMapper.ensureInitialized();
      GetLeadsTimedOutMapper.ensureInitialized();
      GetLeadsForbiddenMapper.ensureInitialized();
      GetLeadsCursorNotFoundMapper.ensureInitialized();
      GetLeadsRejectedMapper.ensureInitialized();
      GetLeadsRateLimitedMapper.ensureInitialized();
      GetLeadsServerErrorMapper.ensureInitialized();
      GetLeadsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadsException';

  @override
  final MappableFields<GetLeadsException> fields = const {};

  static GetLeadsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetLeadsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadsExceptionMappable {}

class GetLeadsNoConnectionMapper extends ClassMapperBase<GetLeadsNoConnection> {
  GetLeadsNoConnectionMapper._();

  static GetLeadsNoConnectionMapper? _instance;
  static GetLeadsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadsNoConnectionMapper._());
      GetLeadsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadsNoConnection';

  @override
  final MappableFields<GetLeadsNoConnection> fields = const {};

  static GetLeadsNoConnection _instantiate(DecodingData data) {
    return GetLeadsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadsNoConnectionMappable {
  @override
  String toString() {
    return GetLeadsNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetLeadsNoConnection,
    );
  }
}

class GetLeadsTimedOutMapper extends ClassMapperBase<GetLeadsTimedOut> {
  GetLeadsTimedOutMapper._();

  static GetLeadsTimedOutMapper? _instance;
  static GetLeadsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadsTimedOutMapper._());
      GetLeadsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadsTimedOut';

  @override
  final MappableFields<GetLeadsTimedOut> fields = const {};

  static GetLeadsTimedOut _instantiate(DecodingData data) {
    return GetLeadsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadsTimedOutMappable {
  @override
  String toString() {
    return GetLeadsTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetLeadsTimedOut,
    );
  }
}

class GetLeadsForbiddenMapper extends ClassMapperBase<GetLeadsForbidden> {
  GetLeadsForbiddenMapper._();

  static GetLeadsForbiddenMapper? _instance;
  static GetLeadsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadsForbiddenMapper._());
      GetLeadsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadsForbidden';

  @override
  final MappableFields<GetLeadsForbidden> fields = const {};

  static GetLeadsForbidden _instantiate(DecodingData data) {
    return GetLeadsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadsForbiddenMappable {
  @override
  String toString() {
    return GetLeadsForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetLeadsForbidden,
    );
  }
}

class GetLeadsCursorNotFoundMapper
    extends ClassMapperBase<GetLeadsCursorNotFound> {
  GetLeadsCursorNotFoundMapper._();

  static GetLeadsCursorNotFoundMapper? _instance;
  static GetLeadsCursorNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadsCursorNotFoundMapper._());
      GetLeadsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadsCursorNotFound';

  @override
  final MappableFields<GetLeadsCursorNotFound> fields = const {};

  static GetLeadsCursorNotFound _instantiate(DecodingData data) {
    return GetLeadsCursorNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadsCursorNotFoundMappable {
  @override
  String toString() {
    return GetLeadsCursorNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetLeadsCursorNotFound,
    );
  }
}

class GetLeadsRejectedMapper extends ClassMapperBase<GetLeadsRejected> {
  GetLeadsRejectedMapper._();

  static GetLeadsRejectedMapper? _instance;
  static GetLeadsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadsRejectedMapper._());
      GetLeadsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadsRejected';

  static Option<String> _$message(GetLeadsRejected v) => v.message;
  static const Field<GetLeadsRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<GetLeadsRejected> fields = const {#message: _f$message};

  static GetLeadsRejected _instantiate(DecodingData data) {
    return GetLeadsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadsRejectedMappable {
  @override
  String toString() {
    return GetLeadsRejectedMapper.ensureInitialized().stringifyValue(
      this as GetLeadsRejected,
    );
  }
}

class GetLeadsRateLimitedMapper extends ClassMapperBase<GetLeadsRateLimited> {
  GetLeadsRateLimitedMapper._();

  static GetLeadsRateLimitedMapper? _instance;
  static GetLeadsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadsRateLimitedMapper._());
      GetLeadsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadsRateLimited';

  @override
  final MappableFields<GetLeadsRateLimited> fields = const {};

  static GetLeadsRateLimited _instantiate(DecodingData data) {
    return GetLeadsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadsRateLimitedMappable {
  @override
  String toString() {
    return GetLeadsRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetLeadsRateLimited,
    );
  }
}

class GetLeadsServerErrorMapper extends ClassMapperBase<GetLeadsServerError> {
  GetLeadsServerErrorMapper._();

  static GetLeadsServerErrorMapper? _instance;
  static GetLeadsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadsServerErrorMapper._());
      GetLeadsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadsServerError';

  static int _$statusCode(GetLeadsServerError v) => v.statusCode;
  static const Field<GetLeadsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetLeadsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetLeadsServerError _instantiate(DecodingData data) {
    return GetLeadsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadsServerErrorMappable {
  @override
  String toString() {
    return GetLeadsServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetLeadsServerError,
    );
  }
}

class GetLeadsUnexpectedMapper extends ClassMapperBase<GetLeadsUnexpected> {
  GetLeadsUnexpectedMapper._();

  static GetLeadsUnexpectedMapper? _instance;
  static GetLeadsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadsUnexpectedMapper._());
      GetLeadsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadsUnexpected';

  static Object _$error(GetLeadsUnexpected v) => v.error;
  static const Field<GetLeadsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetLeadsUnexpected v) => v.stackTrace;
  static const Field<GetLeadsUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetLeadsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetLeadsUnexpected _instantiate(DecodingData data) {
    return GetLeadsUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadsUnexpectedMappable {
  @override
  String toString() {
    return GetLeadsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetLeadsUnexpected,
    );
  }
}

